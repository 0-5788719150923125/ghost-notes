extends RefCounted
class_name Channel

## Channel - a property's value over show time. Built once ([method from_keys]) from keys `{t, v, ease}` - a time in seconds,
## a value, and the [Ease] into that key (a kind's name, or `[name, number...]` with its shape; `smooth` where none is
## written) - and the property's type ([Types]), whose `between` says how a value goes from one key to the next:
##
##   smooth   lerped by the eased share of the way (a number, or a Vector2 or Vector3 one part at a time)
##   arc      degrees, the shortest way round, kept within the type's turn from its `min` (350 to 10 goes through 0)
##   step     the earlier key's value, held until the next key
##   mix      colors mixed in Oklab, where an even step looks even; written #rrggbb in and out
##
## [method at] holds the first key's value before it and the last's after it. Keys at one time are a jump: the later written
## wins from that time on. A whole type's numbers are whole.
##
## What a value is and how it goes are resolved at the build, into packed arrays and ints: [method at] reads no key by name.
## AN UNKNOWN TYPE OR EASE IS AN ERROR, reported and named in [member error]: an unknown type holds each value to the next, an
## unknown ease goes at one pace. Values that cannot go the type's way between (a word in a smooth channel) are held too.
##
## Test: tests/motion/channel_unit.gd.

## How a value goes from one key to the next: the type's `between`.
enum Between { SMOOTH, ARC, STEP, MIX }
## What a value is, resolved once from the first key.
enum Sort { NUMBER, VEC2, VEC3, COLOR, OTHER }

## The ease into a key that writes none.
const EASE := &"smooth"
## A full turn, in an arc's degrees.
const TURN := 360.0

## The property's type, as given.
var type_name := ""
## What was wrong with the keys or the type: "" for nothing.
var error := ""

var _between: Between = Between.STEP
var _sort: Sort = Sort.OTHER
var _whole := false
var _from := 0.0                       # an arc's values are kept within TURN of this (its type's min)
var _written: Array = []               # the keys as given
var _t := PackedFloat64Array()         # each key's time, in order
var _num := PackedFloat64Array()       # NUMBER
var _v2 := PackedVector2Array()        # VEC2
var _v3 := PackedVector3Array()        # VEC3
var _lab := PackedVector3Array()       # COLOR, in Oklab
var _held: Array = []                  # each key's value as at() gives it at that key
var _ease := PackedInt32Array()        # the Ease kind into each key
var _shape := PackedVector4Array()     # ...and its shape


## A channel of [param keys] (`{t, v, ease}`, any order) for a property of type [param type] (a [Types] name).
static func from_keys(keys: Array, type: String) -> Channel:
	var c := Channel.new()
	c._build(keys, type)
	return c


## The value at show time [param t] (seconds): held before the first key and after the last; null with no keys.
func at(t: float) -> Variant:
	var n := _t.size()
	if n == 0:
		return null
	if t <= _t[0]:
		return _held[0]
	if t >= _t[n - 1]:
		return _held[n - 1]
	var i := _t.bsearch(t, false) - 1
	if _between == Between.STEP:
		return _held[i]
	var u := Ease.shaped(_ease[i + 1], (t - _t[i]) / (_t[i + 1] - _t[i]), _shape[i + 1])
	match _sort:
		Sort.NUMBER:
			if _between == Between.ARC:
				return _turned(_num[i], _num[i + 1], u)
			return lerpf(_num[i], _num[i + 1], u)
		Sort.VEC2:
			if _between == Between.ARC:
				return Vector2(_turned(_v2[i].x, _v2[i + 1].x, u), _turned(_v2[i].y, _v2[i + 1].y, u))
			return _v2[i].lerp(_v2[i + 1], u)
		Sort.VEC3:
			if _between == Between.ARC:
				return Vector3(_turned(_v3[i].x, _v3[i + 1].x, u), _turned(_v3[i].y, _v3[i + 1].y, u),
					_turned(_v3[i].z, _v3[i + 1].z, u))
			return _v3[i].lerp(_v3[i + 1], u)
		Sort.COLOR:
			return "#" + from_oklab(_lab[i].lerp(_lab[i + 1], u)).to_html(false)
	return _held[i]


## The keys as they were given.
func keys() -> Array:
	return _written.duplicate(true)


## How many keys it plays (those it could read).
func size() -> int:
	return _t.size()


## [param c] in Oklab: lightness, then green-red and blue-yellow.
static func oklab(c: Color) -> Vector3:
	var lin := c.srgb_to_linear()
	var l := pow(maxf(0.4122214708 * lin.r + 0.5363325363 * lin.g + 0.0514459929 * lin.b, 0.0), 1.0 / 3.0)
	var m := pow(maxf(0.2119034982 * lin.r + 0.6806995451 * lin.g + 0.1073969566 * lin.b, 0.0), 1.0 / 3.0)
	var s := pow(maxf(0.0883024619 * lin.r + 0.2817188376 * lin.g + 0.6299787005 * lin.b, 0.0), 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
		1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
		0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


## The color at [param lab] in Oklab, held to what a screen shows.
static func from_oklab(lab: Vector3) -> Color:
	var l := lab.x + 0.3963377774 * lab.y + 0.2158037573 * lab.z
	var m := lab.x - 0.1055613458 * lab.y - 0.0638541728 * lab.z
	var s := lab.x - 0.0894841775 * lab.y - 1.2914855480 * lab.z
	l = l * l * l
	m = m * m * m
	s = s * s * s
	var lin := Color(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
		-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
		-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
	lin = Color(clampf(lin.r, 0.0, 1.0), clampf(lin.g, 0.0, 1.0), clampf(lin.b, 0.0, 1.0))
	return lin.linear_to_srgb()


# ---------------------------------------------------------------------------
# The build
# ---------------------------------------------------------------------------

func _build(keys: Array, type: String) -> void:
	type_name = type
	_written = keys.duplicate(true)
	var row := Types.of(type)
	if row.is_empty():
		_fail("no type named '%s'" % type)
	else:
		var way := String(row.get("between", ""))
		match way:
			"smooth":
				_between = Between.SMOOTH
			"arc":
				_between = Between.ARC
			"step":
				_between = Between.STEP
			"mix":
				_between = Between.MIX
			_:
				_fail("type '%s' goes between keys by '%s', no way a channel knows" % [type, way])
		_whole = bool(row.get("whole", false))
		_from = float(row.get("min", 0.0))
	var order: Array[int] = []
	for i in keys.size():
		var k: Variant = keys[i]
		var t: Variant = (k as Dictionary).get("t") if k is Dictionary else null
		if not (t is float or t is int) or not (k as Dictionary).has("v"):
			_fail("key %d is not {t, v, ease}" % i)
			continue
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		var ta := float((keys[a] as Dictionary)["t"])
		var tb := float((keys[b] as Dictionary)["t"])
		return ta < tb or (ta == tb and a < b))
	if not order.is_empty():
		_sort = _sort_of((keys[order[0]] as Dictionary)["v"])
	if _between != Between.STEP and not order.is_empty() and not _goes(order, keys):
		_between = Between.STEP
	for i in order:
		var k: Dictionary = keys[i]
		_t.append(float(k["t"]))
		_keep(k["v"])
		_ease_into(k.get("ease", EASE), i)


## Whether every key's value can go this channel's way: the same sort as the first, and a sort its `between` moves.
func _goes(order: Array[int], keys: Array) -> bool:
	var moves := _sort == Sort.COLOR if _between == Between.MIX \
		else _sort in [Sort.NUMBER, Sort.VEC2, Sort.VEC3]
	if not moves:
		_fail("a %s channel cannot go between its values (the first is %s)" % [type_name, type_string(typeof(
			(keys[order[0]] as Dictionary)["v"]))])
		return false
	for i in order:
		if _sort_of((keys[i] as Dictionary)["v"]) != _sort:
			_fail("key %d's value is not the same sort as the first key's" % i)
			return false
	return true


## Key value [param v] kept as [method at] reads it.
func _keep(v: Variant) -> void:
	if _between == Between.STEP:
		if _whole and (v is float or v is int):
			_held.append(int(roundf(float(v))))
		else:
			_held.append(v)
		return
	match _sort:
		Sort.NUMBER:
			_num.append(float(v))
			_held.append(_turned(float(v), float(v), 0.0) if _between == Between.ARC else float(v))
		Sort.VEC2:
			var p := Vector2(v)
			_v2.append(p)
			_held.append(Vector2(_turned(p.x, p.x, 0.0), _turned(p.y, p.y, 0.0)) if _between == Between.ARC else p)
		Sort.VEC3:
			var p := Vector3(v)
			_v3.append(p)
			_held.append(Vector3(_turned(p.x, p.x, 0.0), _turned(p.y, p.y, 0.0), _turned(p.z, p.z, 0.0))
				if _between == Between.ARC else p)
		Sort.COLOR:
			var c := Color.html(String(v)) if not v is Color else Color(v)
			_lab.append(oklab(c))
			_held.append("#" + c.to_html(false))


## The ease written into key [param i] ([param e]: a name, or `[name, number...]`) resolved to its kind and shape.
func _ease_into(e: Variant, i: int) -> void:
	var name: Variant = e
	var numbers: Array = []
	if e is Array and not (e as Array).is_empty():
		name = (e as Array)[0]
		numbers = (e as Array).slice(1)
	var kind := -1
	if name is String or name is StringName:
		kind = Ease.code(StringName(name))
		if kind < 0:
			_fail("key %d eases by '%s', no Ease kind" % [i, name])
	else:
		_fail("key %d's ease is not a name" % i)
	_ease.append(kind)
	_shape.append(Ease.shape_from(kind, numbers))


func _sort_of(v: Variant) -> Sort:
	match typeof(v):
		TYPE_FLOAT, TYPE_INT:
			return Sort.NUMBER
		TYPE_VECTOR2, TYPE_VECTOR2I:
			return Sort.VEC2
		TYPE_VECTOR3, TYPE_VECTOR3I:
			return Sort.VEC3
		TYPE_COLOR:
			return Sort.COLOR
		TYPE_STRING, TYPE_STRING_NAME:
			if _between == Between.MIX and Color.html_is_valid(String(v)):
				return Sort.COLOR
	return Sort.OTHER


## [param u] of the shortest way round from [param a] to [param b] (degrees), kept within a turn of the type's min.
func _turned(a: float, b: float, u: float) -> float:
	var v := a + (fposmod(b - a + TURN * 0.5, TURN) - TURN * 0.5) * u
	return _from + fposmod(v - _from, TURN)


func _fail(why: String) -> void:
	error = why if error.is_empty() else error + "; " + why
	push_error("ghost: Channel - %s" % why)
