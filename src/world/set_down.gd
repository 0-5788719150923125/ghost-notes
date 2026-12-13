extends RefCounted
class_name SetDown

## SetDown - things set down on a surface round what is worked there: what a hand placed lies where it was put (kept on the
## surface), and the rest are packed round it, each other and what is in the way, by a layout's `pack` ([method Layout.pack]).
## What a hand chose for a thing is read from its look by the thing's kind: `places` (`[x, z]`, meters from the middle), `turns`
## (degrees, 0 its front to whoever works there) and `sizes` (times its own).
##
## What stood where is kept by a key of the look's ([method keep]), so a card can list what a scene really has and start a thing's
## place from where it lies.
##
## Touches no tree. Test: tests/world/dressed_top_unit.gd, tests/legacy/bespoke/desk_placed_check.gd.

## How large a hand may make a thing, times its own size: the bounds of the `placed` facet's `size` (data/facets/placed.json).
const SIZED := Vector2(0.4, 2.5)

static var _stood := {}          # a look's key -> {kind: its middle and its turn (x, z, radians)}
static var _stood_lock := Mutex.new()


## A thing to set down: its kind and its set's row, what [method Props.build] made of it, the box its footprint is (its own
## space), how it is packed (`packed`, as [method Layout.pack] takes one) and where it lies (`at`, `turn`, `foot`; `lies` false:
## no room).
class Thing extends RefCounted:
	var kind := ""
	var row := {}
	var made := {}
	var size := AABB()
	var packed := {}
	var lies := false
	var at := Vector2.ZERO
	var turn := 0.0
	var foot := PackedVector2Array()


## Where [param look]'s `places` hold thing [param kind] (x, z), null where they do not: a row `[x, z]`, or `[x, z, x0, z0]` with
## where it lay before a hand moved it.
static func held(look: Dictionary, kind: String) -> Variant:
	var places: Variant = look.get("places")
	var p: Variant = (places as Dictionary).get(kind) if places is Dictionary else null
	if p is Array and (p as Array).size() >= 2 and (p[0] is float or p[0] is int) and (p[1] is float or p[1] is int):
		return Vector2(float(p[0]), float(p[1]))
	return null


## How large [param look]'s `sizes` make thing [param kind], times its own size ([constant SIZED]).
static func sized(look: Dictionary, kind: String) -> float:
	var sizes: Variant = look.get("sizes")
	var own: Variant = (sizes as Dictionary).get(kind) if sizes is Dictionary else null
	return clampf(float(own), SIZED.x, SIZED.y) if own is float or own is int else 1.0


## How [param thing] is turned (radians about the upright): as [param look]'s `turns` say, else [param drawn] - or half a turn
## more where it `reads` and its front would face away.
static func turned(look: Dictionary, thing: Thing, drawn: float) -> float:
	var turns: Variant = look.get("turns")
	var t: Variant = (turns as Dictionary).get(thing.kind) if turns is Dictionary else null
	if t is float or t is int:
		return deg_to_rad(float(t))
	return drawn + PI if bool(thing.row.get("reads", false)) and cos(drawn) < 0.0 else drawn


## The stretch a thin thing lying from [param a] to [param b] (x, z) covers, [param round] of it all about.
static func bar(a: Vector2, b: Vector2, over: float, round: float) -> PackedVector2Array:
	var side := (b - a).orthogonal().normalized() * round
	var along := (b - a).normalized() * over
	return PackedVector2Array([a - along - side, b + along - side, b + along + side, a - along + side])


## Where each of [param things] lies, in the order they were set down (what a hand placed first; one with no room is not among
## them): by [param rule] ([method Layout.pack]) over [param names], clear of [param way] (footprints, x z), what a hand placed
## held inside [param reach], its `gap` round it. One that `aims` is no hand's to place here. [param first_right]: which side the
## first that stands round a band takes.
static func lay(rule: Dictionary, names: Dictionary, things: Array[Thing], look: Dictionary, reach: Rect2, way: Array,
		first_right: bool) -> Array[Thing]:
	var gap := Layout.value(rule["gap"], names)
	var placed := way.duplicate()
	var free: Array[Thing] = []
	var out: Array[Thing] = []
	for t in things:
		var p: Variant = held(look, t.kind)
		if not (p is Vector2) or bool(t.row.get("aims", false)):
			free.append(t)
			continue
		t.at = (p as Vector2).clamp(reach.position, reach.end)
		t.turn = turned(look, t, 0.0)
		t.lies = true
		var half := Vector2(t.size.size.x, t.size.size.z) * 0.5
		var wide := PackedVector2Array()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			t.foot.append(t.at + Layout.turned(half * corner, t.turn))
			wide.append(t.at + Layout.turned((half + Vector2.ONE * gap * 0.5) * corner, t.turn))
		placed.append(wide)
		out.append(t)
	for got: Dictionary in Layout.pack(rule, free.map(func(t: Thing) -> Dictionary: return t.packed), names, placed, first_right):
		var t := free[int(got["i"])]
		t.lies = got.has("at")
		t.at = got.get("at", Vector2.ZERO)
		t.turn = turned(look, t, float(got.get("turn", 0.0)))
		t.foot = got.get("bare", PackedVector2Array())
		out.append(t)
	return out


## [param t] stood where it lies, its footprint's middle there and its foot at [param y].
static func put(t: Thing, y: float) -> void:
	var node: Node3D = t.made["node"]
	node.set_meta("kind", t.kind)
	node.set_meta("at", Vector3(t.at.x, t.at.y, t.turn))
	node.set_meta("foot", t.foot)
	node.rotation.y = t.turn
	var off := Layout.turned(Vector2(t.size.position.x + t.size.size.x * 0.5, t.size.position.z + t.size.size.z * 0.5), t.turn)
	node.position = Vector3(t.at.x - off.x, y, t.at.y - off.y)


# --- what stood ---------------------------------------------------------------------------------------------------------------

## Where each of a set's things stood, `{kind: its middle and its turn}`, kept under [param key].
static func keep(key: String, places: Dictionary) -> void:
	_stood_lock.lock()
	_stood[key] = places
	_stood_lock.unlock()


## What was kept under [param key] ([method keep]), null where no set of it has stood.
static func kept(key: String) -> Variant:
	_stood_lock.lock()
	var got: Variant = _stood.get(key)
	_stood_lock.unlock()
	return (got as Dictionary).duplicate() if got is Dictionary else null
