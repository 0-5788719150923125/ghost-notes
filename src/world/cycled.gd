extends Node3D
class_name Cycled

## Cycled - a row whose copies go through the same few moves over and over, all on one beat ([constant SCHEMA], a row's `cycle`):
## a press, a trolley on its wire, a hook let down and drawn up, a wheel, a thing carried from one station to the next. Rows on
## one `every` keep step for good, so what one lets go another has.
##
## DOWN A LINE, A THING IS HANDED ON BY THE BEAT: each station's copy moves one station on and begins again where it stood, which
## looks like a line going by for ever as long as it ends as the next one begins.
##
## Its copies are drawn as any row's are ([InstancedProps], in their own materials) and their places worked here a frame, from the
## show's clock alone: a scrub, a render and the live show see one moment. For machines by the dozen, not crowds ([constant
## MOST]); what only travels, rises or turns in its thousands is a [Movers]'. A row of one, or one whose copies all go the same
## way together, is moved as one thing ([member _whole]) and costs next to nothing; only copies that each go their own way are
## told one by one.
##
## Test: tests/world/cycled_unit.gd.

const MOST := 240                # copies a row
const MOVES_MOST := 16
const MOVE := {"type": "record", "fields": {
	"at": {"type": "fraction", "required": true, "blurb": "When in the cycle it is so, 0 its start to 1 its end."},
	"by": {"type": "vec3", "length": true, "default": [0.0, 0.0, 0.0],
		"blurb": "How far it is from where it stands then: to its left, up, forward (m)."},
	"turn": {"type": "number", "default": 0.0,
		"blurb": "How far it is turned about its upright (degrees; past 360 it goes round)."},
	"tilt": {"type": "number", "default": 0.0, "blurb": "...tipped forward, over its side axis."},
	"roll": {"type": "number", "default": 0.0, "blurb": "...rolled, over its front axis: a wheel that faces you."},
	"size": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.0, "blurb": "Times its size (0: not there)."},
	"tall": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.0,
		"blurb": "Times its height besides: a level rising, a spring."},
	"even": {"type": "toggle", "default": false,
		"blurb": "Whether it goes on from here at one speed, as a belt or a wheel does; else it starts and stops softly."}}}
const SCHEMA := {"type": "record", "blurb": "Its copies go through the same moves over and over, in step with every other row of the same `every`: presses, hooks, trolleys, wheels, what is handed from station to station.", "fields": {
	"every": {"type": "seconds", "min": 0.2, "max": 600.0, "default": 8.0, "blurb": "How long the whole round takes (s)."},
	"apart": {"type": "fraction", "default": 0.0,
		"blurb": "How much of the round each copy is behind the one before it: 0 all together, 0.25 four take turns."},
	"begins": {"type": "fraction", "default": 0.0, "blurb": "How far into the round it is as the show starts."},
	"about": {"type": "vec3", "length": true, "default": [0.0, 0.0, 0.0],
		"blurb": "The point it turns, tips and grows about, from the middle of its foot: to its left, up, forward (m)."},
	"moves": {"type": "list", "required": true, "of": MOVE, "blurb": "Where it is at moments of the round, in order; between two it goes from one to the other, and after the last back to the first."}}}

var _every := 8.0
var _apart := 0.0
var _begins := 0.0
var _about := Vector3.ZERO
var _at := PackedFloat32Array()
var _by := PackedVector3Array()
var _turned := PackedVector3Array()        # (tilt, turn, roll, radians)
var _size := PackedVector2Array()          # (all ways, upward besides)
var _even := PackedByteArray()
var _frames: Array[Transform3D] = []       # each copy's, its size left out
var _homes: Array[Transform3D] = []        # ...and the way back out of it
var _whole: Node3D = null                  # the copies' node, where they all move as one
var _meshes: Array[MultiMesh] = []
var _which: Array[PackedInt32Array] = []   # ...and which of the copies each draws, none where it is all of them in order
# each mesh's copies as they stand ([method InstancedProps.buffer]), read as it is first moved
var _stand: Array[PackedFloat32Array] = []


## Node [param drawn] ([method InstancedProps.drawn]'s) of copies [param copies] going round as [param said] says; null where
## there is nothing to move. It is put under this in its place. The main thread's.
static func over(drawn: Node3D, copies: InstancedProps.Copies, box: AABB, said: Dictionary) -> Cycled:
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var n := mini(copies.count(), MOST)
	if n == 0 or (d["moves"] as Array).is_empty():
		return null
	var out := Cycled.new()
	out.name = String(drawn.name) + " cycled"
	out._every = float(d["every"])
	out._apart = float(d["apart"])
	out._begins = float(d["begins"])
	out._about = _cm(d["about"])
	var reach := 0.0
	for m: Dictionary in d["moves"]:
		out._at.append(float(m["at"]))
		out._by.append(_cm(m["by"]))
		out._turned.append(Vector3(deg_to_rad(float(m["tilt"])), deg_to_rad(float(m["turn"])), deg_to_rad(float(m["roll"]))))
		out._size.append(Vector2(float(m["size"]), float(m["tall"])))
		out._even.append(1 if m["even"] else 0)
		reach = maxf(reach, out._by[-1].length() + box.size.length() * maxf(float(m["size"]) * maxf(float(m["tall"]), 1.0), 1.0)
			* 2.0)
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var fills := AABB()
	for i in n:
		var x := copies.xforms[i]
		var frame := Transform3D(x.basis.orthonormalized(), x * foot)
		out._frames.append(frame)
		out._homes.append(frame.affine_inverse())
		fills = AABB(frame.origin, Vector3.ZERO) if i == 0 else fills.expand(frame.origin)
	if n == 1 or out._together():
		out._whole = drawn
		out._frames.resize(1)
		out._homes.resize(1)
	reach *= maxf(1.0, copies.xforms[0].basis.y.length())
	fills = fills.grow(reach)
	for c in drawn.get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null or mmi.multimesh == null:
			continue
		# (a square keeps its own middle: how far off it is drawn is measured from there)
		mmi.custom_aabb = mmi.custom_aabb.grow(reach) if mmi.custom_aabb.has_volume() else fills
		out._meshes.append(mmi.multimesh)
		out._which.append(mmi.get_meta(InstancedProps.WHICH) if mmi.has_meta(InstancedProps.WHICH) else PackedInt32Array())
	return out


## Every copy where it is [param t] seconds into the show.
func tick(t: float) -> void:
	if _whole != null:
		_whole.transform = _frames[0] * moved(t, 0) * _homes[0]
		return
	if _stand.is_empty():
		for mm in _meshes:
			_stand.append(mm.buffer)
	var now: Array[Transform3D] = []
	for i in _frames.size():
		now.append(_frames[i] * moved(t, i) * _homes[i])
	for k in _meshes.size():
		_meshes[k].buffer = told(_stand[k], _meshes[k].instance_count, _which[k], now)


## Buffer [param was] of [param count] copies with each moved by its own of [param now] (a move a copy of the row): [param which]
## says which of the row's each is, none where they are all of them in order.
static func told(was: PackedFloat32Array, count: int, which: PackedInt32Array, now: Array[Transform3D]) -> PackedFloat32Array:
	var out := was.duplicate()
	# (a far drawing holds a color a copy too: [method TieredProps.buffer])
	var stride := was.size() / maxi(count, 1)
	for i in count:
		var at := which[i] if i < which.size() else i
		if at >= now.size():
			continue
		var o := i * stride
		var m := now[at]
		for r in 3:
			var of := r * 4
			for c in 4:
				out[o + of + c] = m.basis.x[r] * was[o + c] + m.basis.y[r] * was[o + 4 + c] + m.basis.z[r] * was[o + 8 + c]
			out[o + of + 3] += m.origin[r]
	return out


# Whether its copies, all facing one way, are only ever carried, and all at once: then one of them says where every one is.
func _together() -> bool:
	if _apart != 0.0:
		return false
	for k in _at.size():
		if not _turned[k].is_zero_approx() or not _size[k].is_equal_approx(Vector2.ONE):
			return false
	for f in _frames:
		if not f.basis.is_equal_approx(_frames[0].basis):
			return false
	return true


## How copy [param i] stands from its place at [param t], in its own frame (its foot the middle of it).
func moved(t: float, i: int) -> Transform3D:
	var u := fposmod(t / _every + _begins - _apart * i, 1.0)
	var n := _at.size()
	var a := n - 1
	for k in n:
		if _at[k] <= u:
			a = k
	if u < _at[0]:
		a = n - 1
	var b := (a + 1) % n
	var long := _at[b] - _at[a] + (1.0 if b <= a else 0.0)
	var f := clampf(fposmod(u - _at[a], 1.0) / long, 0.0, 1.0) if long > 0.0001 else 0.0
	if _even[a] == 0:
		f = smoothstep(0.0, 1.0, f)
	var angles := _turned[a].lerp(_turned[b], f)
	var size := _size[a].lerp(_size[b], f)
	# (what is not there is a point: a size of nothing has no way back)
	var wide := maxf(size.x, 0.0001)
	var turn := Basis(Vector3.UP, angles.y) * Basis(Vector3.RIGHT, angles.x) * Basis(Vector3.BACK, angles.z)
	turn = turn * Basis.from_scale(Vector3(wide, maxf(wide * size.y, 0.0001), wide))
	return Transform3D(turn, _by[a].lerp(_by[b], f) + _about - turn * _about)


## What is wrong with [param said], a row's `cycle`, told as [param where].
static func problems(said: Variant, where: String) -> PackedStringArray:
	var out := Schema.problems(said, SCHEMA, where)
	if not out.is_empty() or not said is Dictionary:
		return out
	var last := -1.0
	var moves: Array = (said as Dictionary)["moves"]
	if moves.is_empty() or moves.size() > MOVES_MOST:
		out.append("%s.moves: one to %d of them" % [where, MOVES_MOST])
	for m: Dictionary in moves:
		if float(m["at"]) < last:
			out.append("%s.moves: each comes after the one before it (`at`)" % where)
			break
		last = float(m["at"])
	return out


static func _cm(v: Variant) -> Vector3:
	var a: Array = v
	return Vector3(float(a[0]), float(a[1]), float(a[2])) * 0.01
