extends RefCounted
class_name DrawnOut

## DrawnOut - how a flat thing kept in a hollow one ([Stocked]) comes out of it, is put back and is looked at where it is, as its
## row's `handled` says, and how one is carried past it: nothing goes through a wall, or through another kept there.
##
##   out        up along its own plane until it clears the rim and all that is kept, then on ([method out_of])
##   back       carried over, turned as it will lie, then let straight down into its place ([method into])
##   a look     one on edge is drawn part of the way up and leaned to the eye; one lying is lifted clear, turned over to it and laid
##              down again ([method looked_at])
##   past       a way that crosses the rim is lifted over it, and eased down after ([method lift], [method arc])
##
## Before anything is kept ([method around]) only the arc of a thing laid down is left of it.
##
## No state but what it was made round: a pose is the same whenever it is asked. Test: tests/world/drawn_out_unit.gd.

const FIELDS := {
	"clear": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.02, "blurb": "How far over the rim a thing is carried (meters)."},
	"over": {"type": "fraction", "default": 0.7, "blurb": "One put back is brought over its place in this much of its way, then let down."},
	"arc": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.05, "blurb": "How high one laid down arcs on its way (meters)."},
	"most": {"type": "number", "min": 0.0, "max": 2.0, "default": 0.3, "blurb": "The most it is lifted (meters)."},
	"ease": {"type": "fraction", "default": 0.08, "blurb": "Past the rim, the lift eases away over this much of the way."},
	"land": {"type": "fraction", "default": 0.04, "blurb": "...and is gone in the last of it."},
	"graze": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.008, "blurb": "An edge this far over the rim is not over it yet (meters)."},
	"rise": {"type": "pair", "min": 0.0, "max": 1.0, "default": [0.4, 0.62],
		"blurb": "One on edge looked at is drawn up the larger of these, of its height: less, down to the first, where the picture's top would cut it."},
	"tip": {"type": "number", "min": 0.0, "max": 1.5, "default": 0.2, "blurb": "...its face leaned back to the eye (radians)."},
	"turn": {"type": "number", "min": 0.0, "max": 1.5, "default": 0.75, "blurb": "One lying is held with its far edge this far up (radians)."},
	"looks": {"type": "pair", "min": 1.0, "max": 64.0, "default": [3, 2], "blurb": "How many one search looks at: on edge, and lying."}}

## How finely a way past the rim is walked.
const STEPS := 32
## The part of a thing, from its top, the picture's edge may cut.
const MARGIN := 0.125

var handled := {}
## What it was made round; null where nothing is kept.
var stock: Stocked = null
var kept: Stocked.Kept = null
var world := AABB()

var _size := Vector2.ZERO
var _thick := 0.0
var _top := -INF
var _clear := 0.0
var _most := 0.0
var _arc := 0.0
var _ease := 0.0
var _land := 0.0
var _graze := 0.0
var _puts := 0


func _init(of_handled: Dictionary) -> void:
	handled = of_handled
	_clear = float(handled["clear"])
	_most = float(handled["most"])
	_arc = float(handled["arc"])
	_ease = float(handled["ease"])
	_land = float(handled["land"])
	_graze = float(handled["graze"])


## What [param of_stock] keeps ([param of_kept]) in a hollow thing filling [param bounds], [param puts] of them put back in time.
static func around(of_stock: Stocked, of_kept: Stocked.Kept, bounds: AABB, puts := 0) -> DrawnOut:
	var out := DrawnOut.new(of_stock.row["handled"])
	out.stock = of_stock
	out.kept = of_kept
	out.world = bounds
	out._size = of_stock.size
	out._thick = of_stock.thick
	out._top = maxf(maxf(of_stock.inner.end.y, bounds.end.y), of_kept.top(of_stock.size, of_stock.thick))
	out._puts = puts
	return out


## The height a thing is carried over: the rim, and the highest of those kept.
func top() -> float:
	return _top


## How high one stands where it is kept: nothing, lying.
func stands() -> float:
	return _size.y if kept.way == "upright" else (_size.x if kept.way == "sideways" else 0.0)


# --- in and out


## One kept at [param at], [param f] (0 to 1) of its way straight up out of there.
func raised(at: Transform3D, f: float) -> Transform3D:
	return at.interpolate_with(_over(at), smoothstep(0.0, 1.0, f))


## One kept at [param at], raised clear ([method raised]), [param f] (0 to 1) of its way on to [param to]. [param laid]: it is put
## down there, so turning over its lower edge keeps to the line it travels, and it stays over whatever comes up behind it.
func out_of(at: Transform3D, to: Transform3D, f: float, laid := false) -> Transform3D:
	var from := _over(at)
	var g := smoothstep(0.0, 1.0, f)
	var xf := from.interpolate_with(to, g)
	if laid:
		xf.origin.y += maxf((_size.x * absf(xf.basis.x.y) + _size.y * absf(xf.basis.z.y)) * 0.5, lift(from, to, g))
	return xf


## One put back, [param way] (0 to 1) of its way from [param from] to its place at [param to].
func into(from: Transform3D, to: Transform3D, way: float) -> Transform3D:
	var over := _over(to)
	var share := float(handled["over"])
	if way < share:
		var g := smoothstep(0.0, 1.0, way / share)
		var xf := from.interpolate_with(over, g)
		xf.origin.y += arc(from, over, g)
		return xf
	return over.interpolate_with(to, smoothstep(0.0, 1.0, (way - share) / (1.0 - share)))


func _over(at: Transform3D) -> Transform3D:
	return Transform3D(at.basis, Vector3(at.origin.x, _top + stands() * 0.5 + _clear, at.origin.z))


# --- past it


## How high one laid down is lifted at [param f] of its way (0 to 1, eased) from [param from] to [param to]: an arc, or what carries it
## over the rim; nothing as it lands.
func arc(from: Transform3D, to: Transform3D, f: float) -> float:
	return minf(maxf(sin(PI * f) * _arc, lift(from, to, f)), _most) * smoothstep(1.0, 1.0 - _land, f)


## How high one on its way from [param from] to [param to] is lifted at [param f] of it for its lowest edge to clear the rim and what
## is kept, and one coming up behind it, wherever its way is over them.
func lift(from: Transform3D, to: Transform3D, f: float) -> float:
	var out := 0.0
	if kept == null:
		return out
	var rim := Rect2(world.position.x, world.position.z, world.size.x, world.size.z).grow(-_graze)
	var step := 1.0 / float(STEPS)
	for s in range(1, STEPS):
		var fs := float(s) * step
		var xf := from.interpolate_with(to, fs)
		var b := xf.basis
		# half of what it spans along each axis, turned as it is
		var half := Vector3(
			_size.x * absf(b.x.x) + _size.y * absf(b.z.x) + _thick * absf(b.y.x),
			_size.x * absf(b.x.y) + _size.y * absf(b.z.y) + _thick * absf(b.y.y),
			_size.x * absf(b.x.z) + _size.y * absf(b.z.z) + _thick * absf(b.y.z)) * 0.5
		if not Rect2(xf.origin.x - half.x, xf.origin.z - half.z, half.x * 2.0, half.z * 2.0).intersects(rim):
			continue
		var need := _top + _clear + _thick * 2.0 + half.y - xf.origin.y
		# held for the step either side, eased away after
		out = maxf(out, need * (1.0 - smoothstep(0.0, _ease, absf(f - fs) - step)))
	return out


# --- looked at where it is


## Where the [param which]-th looked at waits: its place, or the middle of what lies there where none has one of its own.
func seat(which: int) -> Transform3D:
	if kept.looked.is_empty():
		var inner := stock.inner
		return Transform3D(Basis.IDENTITY, Vector3(inner.get_center().x, inner.position.y + 0.004, inner.get_center().z))
	return kept.looked[which % kept.looked.size()]


## How many one search looks at: fewer where they lie, each turned over and back.
func looks() -> int:
	return int(handled["looks"][0 if absf(seat(0).basis.y.normalized().y) < 0.7 else 1])


## The [param which]-th looked at, [param beat] (0 to 1) of the way through its look, for a camera at [param eye] with the field of view
## [param fov]: quick to come up and go back, still while it is seen.
func looked_at(which: int, beat: float, eye: Transform3D, fov: float) -> Transform3D:
	var at := seat(which)
	if absf(at.basis.y.normalized().y) < 0.7:
		return _drawn_up(at, beat, eye, fov)
	return _turned_over(at, beat, eye, fov)


## On edge: up along its own plane, then leaned about the line where it leaves the others, its top away from an eye that looks down on
## it, so the side it shows turns up to the eye.
func _drawn_up(at: Transform3D, beat: float, eye: Transform3D, fov: float) -> Transform3D:
	var rise := smoothstep(0.03, 0.22, beat) * (1.0 - smoothstep(0.78, 0.97, beat))
	var lean := smoothstep(0.1, 0.25, beat) * (1.0 - smoothstep(0.75, 0.9, beat))
	var n := at.basis.y.normalized()
	var up := (Vector3.UP - n * n.y).normalized()
	var v := _size.y if kept.way != "sideways" else _size.x
	var hinge := at.origin + up * v * 0.5
	var shown := n if n.dot(eye.origin - at.origin) > 0.0 else -n
	var axis := shown.cross(up).normalized()
	var tip := Basis(axis, float(handled["tip"]) * lean)
	return Transform3D(tip * at.basis, hinge + tip * (at.origin + up * v * rise_of(at, up, v, axis, eye, fov) * rise - hinge))


## How far of its height [param v] one on edge at [param at] is drawn up: less where the picture's top edge would cut into it. [param up]
## is the way it rises, [param axis] what it leans back about.
func rise_of(at: Transform3D, up: Vector3, v: float, axis: Vector3, eye: Transform3D, fov: float) -> float:
	var hinge := at.origin + up * v * 0.5
	var tip := Basis(axis, float(handled["tip"]))
	var least := float(handled["rise"][0])
	var out := float(handled["rise"][1])
	while out > least and not _in_picture(hinge + tip * (up * v * (out - MARGIN)), eye, fov):
		out = maxf(least, out - 0.02)
	return out


static func _in_picture(p: Vector3, eye: Transform3D, fov: float) -> bool:
	var at: Variant = Cameras.project(eye, fov, p)
	return at != null and (at as Vector2).y > 0.0


## Lying, face down: up off its pile first, flat; then turned over toward the eye, the right way round; the way back the same. High
## enough to turn with its low edge over the rim, no higher than the picture, and never lower than clears what it turns over.
func _turned_over(at: Transform3D, beat: float, eye: Transform3D, fov: float) -> Transform3D:
	var inner := stock.inner
	var turn := float(handled["turn"])
	var half := sin(turn) * _size.y * 0.5
	var reach := cos(turn) * _size.y * 0.5
	# toward the eye, and never through the front wall: held low, its near edge is under the rim
	var toward := minf(world.size.z * 0.15, inner.end.z - 0.004 - reach - at.origin.z)
	# clear of the highest thing it turns over, not only its own pile: its corner sweeps through a taller one in front
	var least := maxf(at.origin.y, _ground(at, _size.y * 0.5 + toward)) + half + 0.005
	var high := maxf(maxf(world.end.y, inner.end.y) + half + 0.01, least)
	while high > least and not _in_picture(
			Vector3(at.origin.x, high + half * 0.75, at.origin.z + toward - reach * 0.75), eye, fov):
		high = maxf(least, high - 0.004)
	var rise := smoothstep(0.02, 0.16, beat) * (1.0 - smoothstep(0.84, 0.98, beat))
	var over := smoothstep(0.16, 0.33, beat) * (1.0 - smoothstep(0.67, 0.84, beat))
	var b := at.basis.orthonormalized().slerp(_to_the_eye(turn), over)
	# on its way over it stands on a corner, lower than it is held: carried as high as keeps that corner where the held one's low
	# edge is
	var low := (_size.x * absf(b.x.y) + _size.y * absf(b.z.y)) * 0.5
	var up := maxf((high - at.origin.y) * rise, (high - half - 0.002 - at.origin.y) * rise + low)
	# ...and that corner no nearer the front wall, never moved off its pile for it
	var near := (_size.x * absf(b.x.z) + _size.y * absf(b.z.z)) * 0.5
	return Transform3D(b, at.origin + Vector3(0.0, up, minf(toward * over, maxf(0.0, inner.end.z - 0.004 - near - at.origin.z))))


## One turned over about its long side from where it lay face down, its far edge [param turn] up from lying.
static func _to_the_eye(turn: float) -> Basis:
	var a := PI * 0.5 - turn
	return Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -sin(a), -cos(a)), Vector3(0.0, -cos(a), sin(a)))


## The top of the highest of those kept within [param reach] of [param at], one put back on its pile among them.
func _ground(at: Transform3D, reach: float) -> float:
	var far := reach + _size.y * 0.5
	var mid := Vector2(at.origin.x, at.origin.z)
	var out := -INF
	for list: Array[Transform3D] in [kept.rest, kept.looked, kept.taken]:
		for xf in list:
			if Vector2(xf.origin.x, xf.origin.z).distance_to(mid) < far and not xf.origin.is_equal_approx(at.origin):
				out = maxf(out, Stocked.top_of(xf, _size, _thick))
	if kept.piled and Vector2(kept.back_at.x, kept.back_at.z).distance_to(mid) < far:
		out = maxf(out, kept.back_at.y + float(_puts) * _thick * 1.1)
	return out
