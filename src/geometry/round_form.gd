extends RefCounted
class_name RoundForm

## RoundForm - a round thing a world is built on or in: a tube along any line, as thick as each place on it says, solid or hollow.
## A trunk and its limbs, a root, a cavern and the passages out of it, a round prison's wall, a hooked mountain, and with one
## point alone a ball. Its FACE is the side of it that is lived on: the outside of a solid one, the inside of a hollow one.
##
## A place on it is asked by how far along it is (0 to 1) and the way round (degrees). ROUND: one that stands counts from the
## viewer's side (+z) on toward +x; one that lies counts from straight down, so 0 is its floor, 90 and -90 its walls, 180 its
## ceiling, however it climbs and turns.
##
## LEDGES ([constant LEDGE]) go round it or along it: a street wound round a limb, a gallery to each floor of a round hall, a path
## down a cave. What stands on its face or its ledges is laid by the layout `form` ([method points]).
##
## Where a hollow one goes into another, and where it comes out of a solid one, the wall is open ([method opened]): a mesh says
## how far each of its points is from an opening, and [constant SHADER] leaves out what is inside it.
##
## Centimeters in, meters in its meshes. Pure for its numbers and the seed, and safe on a worker. Test:
## tests/geometry/round_form_unit.gd.

const SHADER := "res://shaders/round_form.gdshader"
const MOST := 48
## How many places along it are worked, the rings and the points round of its mesh, the most of each.
const PLACES := 160
const ROWS := Vector2i(10, 420)
const ROUND := Vector2i(20, 224)
## How steep it stands before its way round is counted from the viewer's side, not from straight down.
const STANDS := 0.72
## How deep a ledge's inner side is let into the wall, a share of its width, and how far apart the points along it are (cm).
const LET_IN := 0.25

const LEDGE := {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name: what the layout `form` follows it by (`ledge`)."},
	"goes": {"type": "choice", "options": ["winding", "rings"], "default": "winding",
		"blurb": "`winding`: from one end to the other, `turns` times round; `rings`: level rings all the way round, `count` of them from `along`'s first to its last: the floors of a round hall."},
	"turns": {"type": "number", "min": -60.0, "max": 60.0, "default": 0.0,
		"blurb": "How many times round it winds (0 straight along it)."},
	"along": {"type": "vec2", "default": [0.0, 1.0], "blurb": "Where along the form it begins and ends, 0 to 1."},
	"start": {"type": "angle", "default": 0.0, "blurb": "Which way round it begins (degrees)."},
	"count": {"type": "whole", "min": 1, "max": 60, "default": 1,
		"blurb": "How many there are: side by side round it, or ring over ring."},
	"wide": {"type": "centimeters", "min": 0.2, "max": 400.0, "default": 6.0,
		"blurb": "How far out from the wall it stands (m)."},
	"thick": {"type": "centimeters", "min": 0.05, "max": 100.0, "default": 1.0, "blurb": "How deep it is (m)."},
	"color": {"type": "color", "default": "", "blurb": "Its color (else the form's `color2`)."}}}

const ROW := {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name: what the layout `form` goes by."},
	"label": {"type": "text", "default": "", "blurb": "What it is, in words."},
	"through": {"type": "list", "length": true, "required": true, "of": {"type": "list", "of": {"type": "number"}},
		"blurb": "The places its middle goes through, [[x, y, z, r], ...] (m, y up, r how thick it is there: its radius, left out `radius`), curving from each to the next; r 0 closes it to a point. One alone is a ball."},
	"radius": {"type": "centimeters", "min": 0.1, "max": 20000.0, "default": 20.0,
		"blurb": "How thick it is where a place does not say: its radius (m)."},
	"hollow": {"type": "toggle", "default": false,
		"blurb": "Whether it is a hollow, its inside what is seen and stood on: a cave, a tunnel, a hall."},
	"within": {"type": "key", "default": "",
		"blurb": "The solid form a hollow one is cut in: it ends where that one does, with an opening in its skin there."},
	"wraps": {"type": "key", "default": "",
		"blurb": "A ball it lies on: pressed out to its skin wherever its line would go through it, as a root round a stone."},
	"floor": {"type": "fraction", "default": 0.0, "blurb": "How much of the lower half of a hollow one that lies is filled level: 0 round, 0.5 a floor halfway down to the bottom."},
	"rough": {"type": "fraction", "default": 0.1,
		"blurb": "How uneven it is, a share of its radius: 0 turned on a lathe, 0.3 a cave."},
	"lump": {"type": "centimeters", "min": 0.2, "max": 8000.0, "default": 0.0,
		"blurb": "How far it is from one swelling to the next (m; 0 about its radius)."},
	"sinews": {"type": "whole", "min": 0, "max": 40, "default": 0,
		"blurb": "How many sinews run along it, as muscles do up a wrist: 5 to 9 an old tree's trunk."},
	"sinew": {"type": "fraction", "default": 0.12, "blurb": "How far they stand out, a share of its radius."},
	"twist": {"type": "number", "min": -20.0, "max": 20.0, "default": 0.5,
		"blurb": "How many times round they go over its length."},
	"color": {"type": "color", "default": "#6b5d50", "blurb": "Its color."},
	"color2": {"type": "color", "default": "#3b322b", "blurb": "...in its hollows, its streaks and its joints."},
	"top": {"type": "color", "default": "", "blurb": "What lies where it faces up: moss, snow, turf, dust (none: nothing)."},
	"streaks": {"type": "fraction", "default": 0.4,
		"blurb": "How much it is streaked along its length: 0 stone, 1 wood's grain."},
	"block": {"type": "centimeters", "max": 400.0, "default": 0.0,
		"blurb": "How long the blocks it is built of are (m; 0 it is of one piece)."},
	"polish": {"type": "fraction", "default": 0.1, "blurb": "How smooth its face is: 0 dry rock, 0.6 wet or worn smooth."},
	"glow": {"type": "fraction", "default": 0.0,
		"blurb": "How much light of its own color it has, for a hollow no sky reaches: 0.05 only just not black."},
	"sea": {"type": "color", "default": "", "blurb": "A ball only: the seas of a world seen whole, its `color` and `color2` their lands, its `top` the ice at its ends, white clouds over it all."},
	"lamps": {"type": "record", "blurb": "Lights hung along the middle of a hollow one; none: none.", "fields": {
		"apart": {"type": "centimeters", "min": 1.0, "max": 20000.0, "default": 200.0,
			"blurb": "How far from one to the next (m)."},
		"color": {"type": "color", "default": "#ffb060", "blurb": "Their color."},
		"light": {"type": "number", "min": 0.0, "max": 8.0, "default": 1.0, "blurb": "How bright they are."},
		"reach": {"type": "number", "min": 0.5, "max": 6.0, "default": 2.2,
			"blurb": "How far their light goes, in its radius there."},
		"off": {"type": "fraction", "default": 0.0, "blurb": "How far up from the middle toward what is over it they hang."}}},
	"ledges": {"type": "list", "of": LEDGE, "default": [],
		"blurb": "The ledges round it or along it, each `{key, goes, turns, along, start, count, wide, thick}`."}}}
const SCHEMA := {"type": "list", "of": ROW, "default": [], "blurb": "Round things the world is built on and in ([RoundForm])."}

## Where the layout `form` lays its points ([Layouts]).
const LAYOUT := {"label": "On a form",
	"blurb": "Places on the face of a round form of the world (`world.forms`): all over it or in level rows, or along one of its ledges. On a hollow one they are on its inside.",
	"fields": {"of": {"type": "key", "required": true, "blurb": "The form."},
		"ledge": {"type": "key", "default": "",
			"blurb": "The ledge of it they stand along; none: they are on the form's own face."},
		"spacing": {"type": "centimeters", "min": 0.05, "required": true,
			"blurb": "How far apart two are, round it or along the ledge (m)."},
		"rise": {"type": "centimeters", "max": 20000.0, "default": 0.0,
			"blurb": "How far it is from one level row of them to the next (m); 0 no rows: scattered, no two nearer than `spacing`."},
		"gap": {"type": "centimeters", "max": 400.0, "default": 0.0,
			"blurb": "How far apart two lots stand (m): what is left of `spacing` is the lot's width."},
		"along": {"type": "vec2", "default": [0.0, 1.0], "blurb": "From where along the form to where, 0 to 1."},
		"around": {"type": "vec2", "default": [0.0, 360.0],
			"blurb": "From which way round to which (degrees): [-60, 60] the floor of one that lies, [120, 240] its ceiling."},
		"stand": {"type": "choice", "options": ["off", "up"], "default": "off",
			"blurb": "On the face: `off` each stands straight off it, its foot on it, whichever way that is - a crystal, a leaf; `up` each stands upright with its back to it, facing away - a window, a balcony, a house on brackets. On a ledge all stand upright."},
		"side": {"type": "choice", "options": ["wall", "middle", "edge"], "default": "wall",
			"blurb": "On a ledge: backs to the wall, down its middle, or along its open edge, facing out."}},
	"names": {"out": "How far along the form it is, 0 to 1.", "round": "Which way round, 0 to 1.",
		"up": "Which way its face looks there: 1 straight up (a floor), 0 a wall, -1 down (a ceiling).",
		"high": "How high it is (m).", "thick": "How thick the form is there: its radius (m).",
		"open": "How far it is from the nearest opening in the face (m, below 0 in one; 9999 with none).",
		"line": "Which row or which ledge, 0 to 1."}}


## One ledge worked: where its inner and outer edges run (cm), and which of the form's ledges it is.
class Run:
	extends RefCounted
	var ledge := {}
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	var along := PackedFloat32Array()
	var around := PackedFloat32Array()


## A form's bulk, its roughness left out: what the forms it opens into, or is cut in, ask of it.
class Bulk:
	extends RefCounted
	const COARSE := 8
	var at := PackedVector3Array()
	var r := PackedFloat32Array()
	var box := AABB()
	var ball := false
	# how far under its middle its floor lies, a share of its radius (1 none)
	var deep := 1.0

	## How far [param p] (cm) is outside it: below 0 in it.
	func outside(p: Vector3) -> float:
		if ball:
			return p.distance_to((at[0] + at[PLACES]) * 0.5) - at[0].distance_to(at[PLACES]) * 0.5
		if not box.has_point(p):
			return 9999.0
		var best := INF
		var near := 0
		for i in range(0, PLACES + 1, COARSE):
			var d := p.distance_to(at[i]) - r[i]
			if d < best:
				best = d
				near = i
		for i in range(maxi(near - COARSE, 0), mini(near + COARSE, PLACES) + 1):
			var d := p.distance_to(at[i]) - r[i]
			if d < best:
				best = d
				near = i
		return maxf(best, at[near].y - r[near] * deep - p.y) if deep < 1.0 else best


var key := ""
var spec := {}
var hollow := false
## How long its middle line is (cm).
var long := 0.0
var _at := PackedVector3Array()       # its middle at PLACES + 1 places (cm)
var _r := PackedFloat32Array()
var _way := PackedVector3Array()      # the way it runs
var _zero := PackedVector3Array()     # the way its round is counted from
var _side := PackedVector3Array()     # ...a quarter round on
var _ball := false
var _lies := false
var _rough := FastNoiseLite.new()
var _lump := 1.0
var _others: Array[Bulk] = []         # the hollows it is open into
var _within: Bulk = null
var _bulk := Bulk.new()
var _lip := 0.0
var _box := AABB()


## The forms [param said] says ([constant SCHEMA]), each open where it meets the others.
static func of(said: Variant, seed: int) -> Array[RoundForm]:
	var out: Array[RoundForm] = []
	var rows: Array = Schema.filled(said, SCHEMA) if said is Array else []
	for r: Variant in rows.slice(0, MOST):
		var f := RoundForm.new()
		f._make(r as Dictionary, hash([seed, String((r as Dictionary)["key"])]), out)
		out.append(f)
	for f in out:
		var host := named(out, String(f.spec["within"])) if f.hollow else null
		if host != null:
			f._within = host._bulk
			f._lip = host.radius(0.5) * (float(host.spec["rough"]) * 0.5 + (float(host.spec["sinew"]) * 0.4
				if int(host.spec["sinews"]) > 0 else 0.0))
	for f in out:
		for h in out:
			if h != f and h.hollow and (f.hollow or h._within == null or h._within == f._bulk) and f._box.intersects(h._box):
				f._others.append(h._bulk)
	return out


## The one of [param forms] called [param name], null for none.
static func named(forms: Array[RoundForm], name: String) -> RoundForm:
	for f in forms:
		if f.key == name:
			return f
	return null


## What is wrong with what is written of [param said] beside its shape: a line each.
static func problems(said: Variant, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not said is Array:
		return out
	if (said as Array).size() > MOST:
		out.append("%s: at most %d" % [at, MOST])
	var keys := PackedStringArray()
	for r: Variant in said:
		if not r is Dictionary:
			continue
		var d: Dictionary = r
		var name := String(d.get("key", ""))
		if keys.has(name):
			out.append("%s: two are called \"%s\"" % [at, name])
		var through: Variant = d.get("through")
		if through is Array:
			if (through as Array).is_empty():
				out.append("%s.%s: it goes through no place" % [at, name])
			for p: Variant in through:
				if not p is Array or (p as Array).size() < 3 or (p as Array).size() > 4:
					out.append("%s.%s.through: each place is [x, y, z] or [x, y, z, r]" % [at, name])
					break
		for to: String in ["within", "wraps"]:
			var other := String(d.get(to, ""))
			if not other.is_empty() and not keys.has(other):
				out.append("%s.%s.%s: \"%s\" is no form written before it" % [at, name, to, other])
		keys.append(name)
	return out


func _make(r: Dictionary, seed: int, before: Array[RoundForm]) -> void:
	spec = r
	key = String(r["key"])
	hollow = bool(r["hollow"])
	var pts := PackedVector3Array()
	var thick := PackedFloat32Array()
	for p: Variant in r["through"]:
		var a: Array = p
		pts.append(Vector3(float(a[0]), float(a[1]), float(a[2])))
		thick.append(maxf(float(a[3]), 0.0) if a.size() > 3 else float(r["radius"]))
	_ball = pts.size() == 1
	if _ball:
		for i in PLACES + 1:
			var a := PI * float(i) / PLACES
			_at.append(pts[0] + Vector3.UP * -cos(a) * thick[0])
			_r.append(sin(a) * thick[0])
	else:
		_curve(pts, thick)
	var stone := named(before, String(r["wraps"]))
	if stone != null:
		_lay_on(stone)
	for i in _at.size():
		long += _at[i].distance_to(_at[i - 1]) if i > 0 else 0.0
		var d := _at[mini(i + 1, PLACES)] - _at[maxi(i - 1, 0)]
		_way.append(d.normalized() if d.length() > 1e-5 else (Vector3.UP if i == 0 else _way[i - 1]))
	_turned()
	var most := 0.0
	for t in _r:
		most = maxf(most, t)
	_lump = float(r["lump"]) if float(r["lump"]) > 0.0 else maxf(most, 0.5)
	_rough.seed = seed
	_rough.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rough.frequency = 1.0 / _lump
	_rough.fractal_octaves = 3
	for i in _at.size():
		var b := AABB(_at[i] - Vector3.ONE * _r[i] * 1.5, Vector3.ONE * _r[i] * 3.0)
		_box = b if i == 0 else _box.merge(b)
	_bulk.at = _at
	_bulk.r = _r
	_bulk.box = _box
	_bulk.ball = _ball
	_bulk.deep = 1.0 - float(spec["floor"]) if hollow and _lies else 1.0


# Its middle line through [param pts], as many places as it is worked at, evenly along it.
func _curve(pts: PackedVector3Array, thick: PackedFloat32Array) -> void:
	const FINE := 24
	var fine := PackedVector3Array()
	var r := PackedFloat32Array()
	var n := pts.size()
	for i in n - 1:
		for k in FINE:
			var t := float(k) / FINE
			fine.append(pts[i].cubic_interpolate(pts[i + 1], pts[i - 1] if i > 0 else pts[i] * 2.0 - pts[i + 1],
				pts[i + 2] if i + 2 < n else pts[i + 1] * 2.0 - pts[i], t))
			r.append(maxf(cubic_interpolate(thick[i], thick[i + 1], thick[maxi(i - 1, 0)], thick[mini(i + 2, n - 1)], t), 0.0))
	fine.append(pts[n - 1])
	r.append(thick[n - 1])
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, fine.size()):
		lengths.append(lengths[i - 1] + fine[i].distance_to(fine[i - 1]))
	var total := maxf(lengths[-1], 1e-4)
	var at := 0
	for k in PLACES + 1:
		var want := total * k / PLACES
		while at < fine.size() - 2 and lengths[at + 1] < want:
			at += 1
		var t := clampf((want - lengths[at]) / maxf(lengths[at + 1] - lengths[at], 1e-6), 0.0, 1.0)
		_at.append(fine[at].lerp(fine[at + 1], t))
		_r.append(lerpf(r[at], r[at + 1], t))


# Its line pressed out of ball [param stone]: half of it in the ball's skin where it would go through.
func _lay_on(stone: RoundForm) -> void:
	var middle := (stone._at[0] + stone._at[PLACES]) * 0.5
	var far := stone._at[0].distance_to(stone._at[PLACES]) * 0.5
	for i in _at.size():
		var d := _at[i] - middle
		var least := far + _r[i] * 0.35
		if d.length() < least:
			_at[i] = middle + (d.normalized() if d.length() > 1e-3 else Vector3.UP) * least


# The way its round is counted from at each place, carried along it without a twist: the viewer's side of one that stands,
# straight down for one that lies.
func _turned() -> void:
	var rise := 0.0
	for w in _way:
		rise += absf(w.y)
	_lies = not _ball and rise / _way.size() < STANDS
	var zero := Vector3.DOWN if _lies else Vector3.BACK
	for i in _way.size():
		var w := _way[i]
		if _ball:
			w = Vector3.UP
		var flat := zero - w * zero.dot(w)
		if flat.length() < 0.05:
			flat = w.cross(Vector3.RIGHT if absf(w.x) < 0.8 else Vector3.BACK)
		zero = flat.normalized()
		if _lies:
			var down := Vector3.DOWN - w * Vector3.DOWN.dot(w)
			if down.length() > 0.15:
				zero = zero.slerp(down.normalized(), 0.35 if zero.dot(down) > -0.9 * down.length() else 0.0).normalized()
		_zero.append(zero)
		_side.append(w.cross(zero).normalized())
		_way[i] = w


# --- a place on it ---------------------------------------------------------------------------------

func _place(u: float) -> Vector2:
	var x := clampf(u, 0.0, 1.0) * PLACES
	var i := mini(int(x), PLACES - 1)
	return Vector2(i, x - i)


## Its middle at [param u] of the way along it (cm), and how thick it is there.
func middle(u: float) -> Vector3:
	var k := _place(u)
	return _at[int(k.x)].lerp(_at[int(k.x) + 1], k.y)


func radius(u: float) -> float:
	var k := _place(u)
	return lerpf(_r[int(k.x)], _r[int(k.x) + 1], k.y)


## The way it runs at [param u].
func way(u: float) -> Vector3:
	var k := _place(u)
	return _way[int(k.x)].lerp(_way[int(k.x) + 1], k.y).normalized()


## The way from its middle to its face, [param deg] degrees round at [param u].
func toward(u: float, deg: float) -> Vector3:
	var k := _place(u)
	var i := int(k.x)
	var a := deg_to_rad(deg)
	return (_zero[i].lerp(_zero[i + 1], k.y) * cos(a) + _side[i].lerp(_side[i + 1], k.y) * sin(a)).normalized()


## The place on its face [param deg] degrees round at [param u] of the way along (cm).
func on(u: float, deg: float) -> Vector3:
	var c := middle(u)
	var d := toward(u, deg)
	var r := radius(u)
	var p := c + d * r
	var out := r
	var rough := float(spec["rough"])
	if rough > 0.0:
		out += r * rough * _rough.get_noise_3dv(p)
	var sinews := int(spec["sinews"])
	if sinews > 0:
		var s := absf(cos(deg_to_rad(deg) * sinews * 0.5 + float(spec["twist"]) * TAU * u * 0.5 * sinews
			+ _rough.get_noise_2d(u * _lump * 3.0, 40.0) * 1.2))
		out += r * float(spec["sinew"]) * (s - 0.6)
	if hollow and _lies and float(spec["floor"]) > 0.0:
		var down := cos(deg_to_rad(deg))
		var deep := r * (1.0 - float(spec["floor"]))
		if down > 0.0 and out * down > deep:
			out = (deep + r * rough * 0.06 * _rough.get_noise_3dv(p * 5.0)) / down
	return c + d * out


## Which way its face looks there: out of a solid one, into a hollow one.
func faces(u: float, deg: float) -> Vector3:
	var du := maxf(0.6 / PLACES, 1e-3)
	var along := on(minf(u + du, 1.0), deg) - on(maxf(u - du, 0.0), deg)
	var round := on(u, deg + 2.0) - on(u, deg - 2.0)
	var d := toward(u, deg)
	var n := along.cross(round)
	n = n.normalized() if n.length() > 1e-6 else d
	if n.dot(d) < 0.0:
		n = -n
	return -n if hollow else n


## How far [param p] (cm) is outside it, on the whole: below 0 in it.
func outside(p: Vector3) -> float:
	return _bulk.outside(p)


## How far [param p] (cm) on its face is from where the face is open: below 0 what is left out; 9999 with no opening near.
func opened(p: Vector3) -> float:
	var out := 9999.0
	for h in _others:
		out = minf(out, h.outside(p))
	if _within != null:
		# (let a little through the skin it is cut in, so no slit shows between the two)
		out = minf(out, _lip - _within.outside(p))
	return out


## The frame of something set on its face at [param u], [param deg] (cm): its foot there, its up off the face, or ([param
## upright]) its up straight up and its front away from the face.
func frame(u: float, deg: float, upright := false) -> Transform3D:
	var n := faces(u, deg)
	var at := on(u, deg)
	if upright:
		var front := Vector3(n.x, 0.0, n.z)
		if front.length() < 0.05:
			front = Vector3(way(u).x, 0.0, way(u).z)
		front = front.normalized() if front.length() > 1e-4 else Vector3.BACK
		return Transform3D(Basis(Vector3.UP.cross(front), Vector3.UP, front), at)
	var z := way(u)
	z = (z - n * z.dot(n)).normalized()
	return Transform3D(Basis(n.cross(z), n, z), at)


# --- its ledges --------------------------------------------------------------------------------------

## Each ledge it has, worked: one for each of its `count`.
func runs() -> Array[Run]:
	var out: Array[Run] = []
	for l: Variant in spec["ledges"]:
		var d: Dictionary = l
		var count := int(d["count"])
		var from := Layouts._v2(d, "along", Vector2(0.0, 1.0))
		var rings := String(d["goes"]) == "rings"
		for k in count:
			var run := Run.new()
			run.ledge = d
			var share := float(k) / float(maxi(count - 1, 1)) if rings else float(k) / float(count)
			var u0 := lerpf(from.x, from.y, share) if rings else from.x
			var u1 := u0 if rings else from.y
			var turns := 1.0 if rings else float(d["turns"])
			var around := TAU * radius((u0 + u1) * 0.5) * absf(turns)
			var n := clampi(int(Vector2(around, long * absf(u1 - u0)).length() / maxf(float(d["wide"]) * 0.5, 0.4)), 12, 3000)
			for i in n + 1:
				var t := float(i) / n
				_on_ledge(run, lerpf(u0, u1, t), float(d["start"]) + 360.0 * (turns * t + (0.0 if rings else share)), turns, u1
					- u0)
			out.append(run)
	return out


func _on_ledge(run: Run, u: float, deg: float, turns: float, span: float) -> void:
	var p := on(u, deg)
	const D := 0.002
	var next := on(clampf(u + D * signf(span), 0.0, 1.0) if span != 0.0 else u, deg + 360.0 * turns
		* (D / absf(span) if span != 0.0 else D))
	var w := next - p
	if w.length() < 1e-5:
		w = way(u)
	var out := w.cross(Vector3.UP)
	var n := -toward(u, deg) if hollow else toward(u, deg)
	if out.length() < 1e-4:
		return
	out = out.normalized()
	if out.dot(n) < 0.0:
		out = -out
	var wide := float(run.ledge["wide"])
	run.inner.append(p - out * wide * LET_IN)
	run.outer.append(p + out * wide)
	run.along.append(u)
	run.around.append(deg)


# --- what is laid on it ------------------------------------------------------------------------------

## The places the layout `form` [param lay] makes on [param form], drawn with [param seed]: each with the frame a thing is set in
## ([member Layouts.Points.frames]).
static func points(lay: Dictionary, form: RoundForm, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	if form == null:
		return out
	if not String(lay.get("ledge", "")).is_empty():
		form._along_ledges(lay, out)
		return out
	var spacing := maxf(float(lay["spacing"]), 0.05)
	var along := Layouts._v2(lay, "along", Vector2(0.0, 1.0))
	var around := Layouts._v2(lay, "around", Vector2(0.0, 360.0))
	var rise := float(lay.get("rise", 0.0))
	var upright := String(lay.get("stand", "off")) == "up"
	var lot := Vector2(maxf(spacing - float(lay.get("gap", 0.0)), 0.05), maxf(rise - float(lay.get("gap", 0.0)), 0.05))
	var share := clampf(absf(around.y - around.x) / 360.0, 0.0, 1.0)
	if rise > 0.0:
		var rows := maxi(int(form.long * absf(along.y - along.x) / rise), 1)
		for k in rows:
			var u := lerpf(along.x, along.y, (k + 0.5) / rows)
			var n := int(TAU * form.radius(u) * share / spacing)
			for i in n:
				if out.count() >= Layouts.MOST:
					return out
				form._add(out, u, lerpf(around.x, around.y, (i + 0.5) / n), lot, upright, float(k) / float(maxi(rows - 1, 1)))
		return out
	# (scattered: as many tries as would cover its face, each kept where none is too near)
	var near := {}
	var dice := Roll.rng(seed, "form")
	var most := 0.0
	var mean := 0.0
	for i in 17:
		var r := form.radius(lerpf(along.x, along.y, i / 16.0))
		most = maxf(most, r)
		mean += r / 17.0
	var tries := mini(int(TAU * mean * share * form.long * absf(along.y - along.x) / (spacing * spacing) * 2.6), Layouts.MOST * 4)
	for _i in tries:
		var u := lerpf(along.x, along.y, dice.randf())
		var deg := lerpf(around.x, around.y, dice.randf())
		if dice.randf() * most > form.radius(u) or out.count() >= Layouts.MOST:
			continue
		var p := form.on(u, deg)
		var c := Vector3i((p / spacing).floor())
		var free := true
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for q: Vector3 in near.get(c + Vector3i(x, y, z), []):
						free = free and q.distance_to(p) >= spacing
		if not free:
			continue
		if not near.has(c):
			near[c] = []
		(near[c] as Array).append(p)
		form._add(out, u, deg, lot, upright, 0.0)
	return out


func _add(out: Layouts.Points, u: float, deg: float, lot: Vector2, upright: bool, line: float) -> void:
	var f := frame(u, deg, upright)
	var open := opened(f.origin)
	if open < 0.0:
		return
	out.add(Vector2(f.origin.x, f.origin.z), lot, 0.0, {"out": u, "round": fposmod(deg, 360.0) / 360.0,
		"up": faces(u, deg).y, "high": f.origin.y, "thick": radius(u), "open": open, "line": line})
	out.base[out.count() - 1] = f.origin.y
	out.frames.append(f)
	out.backed = upright


func _along_ledges(lay: Dictionary, out: Layouts.Points) -> void:
	var spacing := maxf(float(lay["spacing"]), 0.05)
	var side := String(lay.get("side", "wall"))
	var along := Layouts._v2(lay, "along", Vector2(0.0, 1.0))
	var mine := runs().filter(func(r: Run) -> bool: return String(r.ledge["key"]) == String(lay["ledge"]))
	for k in mine.size():
		var r: Run = mine[k]
		var wide := float(r.ledge["wide"])
		var gone := spacing * 0.5
		for i in range(1, r.inner.size()):
			var a := r.inner[i - 1].lerp(r.outer[i - 1], LET_IN / (1.0 + LET_IN))
			var b := r.inner[i].lerp(r.outer[i], LET_IN / (1.0 + LET_IN))
			var step := (r.outer[i - 1] if side == "edge" else a).distance_to(r.outer[i] if side == "edge" else b)
			while gone <= step and step > 1e-5:
				var t := gone / step
				gone += spacing
				var u := lerpf(r.along[i - 1], r.along[i], t)
				if u < minf(along.x, along.y) or u > maxf(along.x, along.y) or out.count() >= Layouts.MOST:
					continue
				var from := a.lerp(b, t)
				var to := r.outer[i - 1].lerp(r.outer[i], t)
				var front := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
				var at := from if side == "wall" else from.lerp(to, 0.5 if side == "middle" else 0.96)
				var open := opened(from)
				if open < 0.0 or not front.is_finite() or front.length() < 0.5:
					continue
				var deg := lerpf(r.around[i - 1], r.around[i], t)
				out.add(Vector2(at.x, at.z), Vector2(maxf(spacing - float(lay.get("gap", 0.0)), 0.05), wide), 0.0, {"out": u,
					"round": fposmod(deg, 360.0) / 360.0, "up": 1.0, "high": at.y, "thick": radius(u), "open": open,
					"line": float(k) / float(maxi(mine.size() - 1, 1))})
				out.base[out.count() - 1] = at.y
				out.frames.append(Transform3D(Basis(Vector3.UP.cross(front), Vector3.UP, front), at))
			gone -= step
	out.backed = side == "wall"


# --- its meshes --------------------------------------------------------------------------------------

## Its face (meters): UV how far round and along it a point is (cm), UV2 how far it is from an opening (cm) and which way along
## it lies (0 to 1).
func mesh() -> ArrayMesh:
	var most := 0.0
	for r in _r:
		most = maxf(most, r)
	var round := clampi(int(sqrt(most) * 9.0) + 8 * int(spec["sinews"]), ROUND.x, ROUND.y)
	var rows := clampi(int(long / maxf(TAU * most / round, 0.2)), ROWS.x, ROWS.y)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var open := PackedVector2Array()
	for j in rows + 1:
		var u := float(j) / rows
		for i in round + 1:
			var deg := 360.0 * float(i) / round
			var p := on(u, deg if i < round else 0.0)
			verts.append(p * 0.01)
			uvs.append(Vector2(deg / 360.0 * TAU * most, u * long))
			open.append(Vector2(opened(p) if not _others.is_empty() or _within != null else 9999.0, u))
	var index := PackedInt32Array()
	for j in rows:
		for i in round:
			var a := j * (round + 1) + i
			var b := a + round + 1
			index.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]) if hollow
				else PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	return _as_mesh(verts, uvs, open, index, round + 1)


func _as_mesh(verts: PackedVector3Array, uvs: PackedVector2Array, open: PackedVector2Array, index: PackedInt32Array,
	round := 0) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for t in range(0, index.size(), 3):
		var n := (verts[index[t + 2]] - verts[index[t]]).cross(verts[index[t + 1]] - verts[index[t]])
		for k in 3:
			normals[index[t + k]] += n
	if round > 0:
		for j in verts.size() / round:
			# (its first point round and its last are one)
			var n := normals[j * round] + normals[j * round + round - 1]
			normals[j * round] = n
			normals[j * round + round - 1] = n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = open
	arrays[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.tell(m, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	return m


## How far round it is where it is widest (cm): its mesh's UV once round.
func girth() -> float:
	var most := 0.0
	for r in _r:
		most = maxf(most, r)
	return TAU * most


## How far it is from one swelling of it to the next (cm).
func lump() -> float:
	return _lump


## Its ledges of one color as a mesh (meters): `[[color as written, mesh], ...]`.
func ledge_meshes() -> Array:
	var by := {}
	for r in runs():
		var c := String(r.ledge["color"])
		if not by.has(c):
			by[c] = []
		(by[c] as Array).append(r)
	var out := []
	for c: String in by:
		var verts := PackedVector3Array()
		var uvs := PackedVector2Array()
		var open := PackedVector2Array()
		var index := PackedInt32Array()
		for r: Run in by[c]:
			_ledge_in(r, verts, uvs, open, index)
		if not index.is_empty():
			out.append([c, _as_mesh(verts, uvs, open, index)])
	return out


func _ledge_in(r: Run, verts: PackedVector3Array, uvs: PackedVector2Array, open: PackedVector2Array,
	index: PackedInt32Array) -> void:
	var deep := Vector3.DOWN * float(r.ledge["thick"])
	var wide := float(r.ledge["wide"])
	var n := r.inner.size()
	# (its top, its edge and its underside, each with points of its own so the corners between them are sharp)
	for side: Array in [[r.inner, Vector3.ZERO, r.outer, Vector3.ZERO, 0.0], [r.outer, Vector3.ZERO, r.outer, deep, wide],
			[r.outer, deep, r.inner, deep * 1.6, wide + deep.length()]]:
		var first := verts.size()
		var gone := 0.0
		var a: PackedVector3Array = side[0]
		var b: PackedVector3Array = side[2]
		for i in n:
			gone += r.outer[i].distance_to(r.outer[i - 1]) if i > 0 else 0.0
			var p := a[i] + (side[1] as Vector3)
			var q := b[i] + (side[3] as Vector3)
			verts.append(p * 0.01)
			verts.append(q * 0.01)
			uvs.append(Vector2(float(side[4]), gone))
			uvs.append(Vector2(float(side[4]) + p.distance_to(q), gone))
			var at := r.inner[i].lerp(r.outer[i], LET_IN / (1.0 + LET_IN))
			var o := opened(at) if not _others.is_empty() or _within != null else 9999.0
			open.append(Vector2(o, r.along[i]))
			open.append(Vector2(o, r.along[i]))
		for i in n - 1:
			var k := first + i * 2
			var up := (verts[k + 1] - verts[k]).cross(verts[k + 2] - verts[k])
			var want := Vector3.UP if first == verts.size() - n * 2 and side[4] == 0.0 \
				else (Vector3.DOWN if a == r.outer and b == r.inner
				else r.outer[i] - r.inner[i])
			# (a face is seen from where its points run clockwise)
			if up.dot(want) > 0.0:
				index.append_array(PackedInt32Array([k, k + 2, k + 1, k + 1, k + 2, k + 3]))
			else:
				index.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))


## Where its lamps hang: `[[its place (m), how far its light goes (m)], ...]`.
func lamps() -> Array:
	var out := []
	if not spec.get("lamps") is Dictionary:
		return out
	var l: Dictionary = spec["lamps"]
	var n := clampi(roundi(long / float(l["apart"])), 1, 64)
	for i in n:
		var u := (i + 0.5) / n
		var r := radius(u)
		out.append([(middle(u) + Vector3.UP * r * float(l["off"]) * 0.8) * 0.01, r * float(l["reach"]) * 0.01])
	return out


## The box it fills (m).
func box() -> AABB:
	return AABB(_box.position * 0.01, _box.size * 0.01)
