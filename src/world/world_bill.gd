extends RefCounted
class_name WorldBill

## WorldBill - what a wide world costs to draw, counted and never timed: the triangles and the draws seen at a moment of its own
## camera's way, and which of its rows they are. The same world has the same bill on any machine, with no card at all, so it is
## what a person is shown (the Distributions card), what an agent is told of what it laid, and what a test holds a world to
## ([WorldTiers]' `budget`).
##
## [method of] takes the numbers of all that is drawn many at once under a root, on whatever thread stands it; [method worst]
## counts them from the places an eye goes ([method eyes]), on a worker. What is counted is all of it, as a render has it: a
## lighter level draws less. A square is seen where any of its box may be: a few more are counted than a card draws. What casts a
## shadow is counted wherever it is near enough to, once.
##
## Test: tests/world/world_bill_unit.gd.

## How many moments of a show are looked at.
const MOMENTS := 24
## A row of less than this share of a bill is not told of by itself.
const TOLD := 0.02
## How far off a thing's shadow may fall, in its own reaches.
const SHADES := 2.0


var rows := PackedStringArray()
var _of := PackedInt32Array()          # each node's row
var _at := PackedVector3Array()        # ...the middle of its box, and how far that reaches
var _reach := PackedFloat32Array()
var _from := PackedFloat32Array()      # ...from how far off to how far off it is drawn (0: for ever)
var _to := PackedFloat32Array()
var _faces := PackedInt32Array()       # ...the triangles of all its copies, and its draws
var _draws := PackedInt32Array()
var _shade := PackedByteArray()        # ...whether it is only a shadow


## What is seen at one moment.
class Moment:
	var t := 0.0
	var triangles := 0
	var shadows := 0
	var draws := 0
	var by := {}          # row -> its triangles, its shadows' too

	func all() -> int:
		return triangles + shadows

	## Those as plain values: the shares of the rows that are any part of it, the most first.
	func told() -> Dictionary:
		var keys := by.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return int(by[a]) > int(by[b]))
		var shares := {}
		for k: String in keys:
			var share := float(by[k]) / maxf(float(all()), 1.0)
			if share >= TOLD:
				shares[k] = snappedf(share, 0.01)
		return {"t": t, "triangles": triangles, "shadows": shadows, "draws": draws, "by": shares}


## The numbers of what is drawn many at once under [param root], in the tree or out of it.
static func of(root: Node3D) -> WorldBill:
	var out := WorldBill.new()
	var ids := {}
	var weighs := {}
	for n in root.find_children("*", "MultiMeshInstance3D", true, false):
		var m := n as MultiMeshInstance3D
		var many := m.multimesh
		if many == null or many.mesh == null or many.instance_count == 0:
			continue
		var xf := m.transform
		var up := m.get_parent()
		var row: Node = m
		while up != null and up != root:
			if up is Node3D:
				xf = (up as Node3D).transform * xf
			row = up
			up = up.get_parent()
		var key := String(row.name).get_slice(" ", 0)
		if not ids.has(key):
			ids[key] = out.rows.size()
			out.rows.append(key)
		if not weighs.has(many.mesh):
			weighs[many.mesh] = _weight(many.mesh)
		var box := xf * (m.custom_aabb if m.custom_aabb.size != Vector3.ZERO else many.get_aabb())
		var weight: Vector2i = weighs[many.mesh]
		out._of.append(ids[key])
		out._at.append(box.get_center())
		out._reach.append(box.size.length() * 0.5)
		out._from.append(m.visibility_range_begin)
		out._to.append(m.visibility_range_end)
		out._faces.append(weight.x * many.instance_count)
		out._draws.append(weight.y)
		out._shade.append(1 if m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY else 0)
	return out


# A mesh's triangles and its surfaces.
static func _weight(mesh: Mesh) -> Vector2i:
	var n := 0
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh:
			var i := (mesh as ArrayMesh).surface_get_array_index_len(s)
			n += (i if i > 0 else (mesh as ArrayMesh).surface_get_array_len(s)) / 3
		else:
			n += mesh.get_faces().size() / 3
	return Vector2i(n, mesh.get_surface_count())


## How many copies' nodes it counts.
func size() -> int:
	return _of.size()


## [constant MOMENTS] moments evenly through [param length] seconds of [param shots]: `[t, EyeShot]` each. The app's thread's.
static func eyes(shots: ShownShots, length: float) -> Array[Array]:
	var out: Array[Array] = []
	for i in MOMENTS:
		var t := (i + 0.5) * length / MOMENTS
		var eye := shots.eye.call(t) as EyeShot
		if eye != null:
			out.append([t, eye])
	return out


## What is seen from [param eye] in a frame [param aspect] wide for its height.
func seen(eye: EyeShot, aspect: float) -> Moment:
	var out := Moment.new()
	var look := (eye.at - eye.eye).normalized()
	# (its cone is round the frame's corners: the lens is the short side's)
	var half := tan(deg_to_rad(eye.fov * 0.5))
	var wide := atan(half * sqrt(1.0 + pow(maxf(aspect, 1.0 / aspect), 2.0)))
	var c := cos(wide)
	var s := sin(wide)
	var by := PackedInt64Array()
	by.resize(rows.size())
	var shades := SunReach.of(eye, aspect)
	for i in _of.size():
		var to := _at[i] - eye.eye
		var off := to.length()
		if off < _from[i] or (_to[i] > 0.0 and off > _to[i]):
			continue
		if _shade[i] == 1:
			# (what is past the maps' reach, by more than it is large, throws no shadow into the frame)
			if off - _reach[i] * SHADES > shades:
				continue
			out.shadows += _faces[i]
		else:
			var along := to.dot(look)
			if off > _reach[i] and sqrt(maxf(off * off - along * along, 0.0)) * c - along * s > _reach[i]:
				continue
			out.triangles += _faces[i]
			out.draws += _draws[i]
		by[_of[i]] += _faces[i]
	for i in rows.size():
		if by[i] > 0:
			out.by[rows[i]] = by[i]
	return out


## The dearest of moments [param at] ([method eyes]), null where there are none.
func worst(at: Array[Array], aspect: float) -> Moment:
	var out: Moment = null
	for one in at:
		var m := seen(one[1] as EyeShot, aspect)
		m.t = float(one[0])
		if out == null or m.all() > out.all():
			out = m
	return out


## Bill [param told] ([method Moment.told], with the `budget` it is held to) in a line.
static func line(told: Dictionary) -> String:
	if told.is_empty():
		return ""
	var out := "%.1fM triangles at %s" % [(int(told["triangles"]) + int(told["shadows"])) / 1e6, Clock.text(float(told["t"]))]
	var budget := int(told.get("budget", 0))
	return out if budget <= 0 else out + ", %.1f times what is drawn easily" % (
		float(int(told["triangles"]) + int(told["shadows"])) / budget)


## Bill [param told] as a person is shown it, grayed ([UsedList]); [param names] what each row is called.
static func used(told: Dictionary, names: Dictionary) -> Array[Used]:
	var out: Array[Used] = []
	if told.is_empty():
		return out
	var u := Used.new("bill", "To draw", line(told),
		"Counted where the most of it is seen, all of it drawn: the live show draws less where this machine cannot keep up.")
	u.say("seen", "Seen", "%.1fM triangles" % (int(told["triangles"]) / 1e6), "What faces the camera then.")
	u.say("shadows", "Shadows", "%.1fM triangles" % (int(told["shadows"]) / 1e6), "What casts one then, seen or not.")
	u.say("draws", "Draws", str(int(told["draws"])), "How many groups of copies are drawn: each is work for the processor.")
	for k: String in told["by"]:
		u.say("row_" + k, String(names.get(k, k)), "%d%%" % roundi(float(told["by"][k]) * 100.0),
			"Its share of all those triangles.")
	out.append(u)
	return out
