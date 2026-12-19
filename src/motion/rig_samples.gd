extends RefCounted
class_name RigSamples

## RigSamples - a mounted format's things as the show audit reads them ([ShowAudit]). A format that answers `audit_things()`
## (`{key: {node, kind, held, ground}}`: every thing it works, by the node its [PropRig] places, its role, whether a hand holds
## it now and whether it is the ground itself) is sampled: each thing where it stands in the world, its parts as [method
## Props.build] made them - each mesh in its own part's frame, a `ball` round, a fur's strands soft and a brush's tuft bending -
## and whether it is shown; the camera its stage sees through is the eye; and the ground it stands on, where it answers
## `audit_surfaces()` (`[{name, y, outline, thick, node}]`, each in its node's space), laid in the world.
##
## Reads nodes only, never moves or makes one: a probe advances the format and asks [method frame] once a frame after. A part's
## own box is worked out once, from its mesh; a frame reads where things stand, and hands back the same parts while a thing's
## parts stand as they did, so what has not moved is never measured again.

## The most pieces a mesh is measured as, each on its own; past it, one (a tuft's hairs).
const PIECES_MOST := 16
## A piece's box cut in two ([method _split]) while the halves' boxes hold less than this share of it, down to this long (m), at
## most this many cuts deep.
const SPLIT_GAIN := 0.6
const SPLIT_LEAST := 0.08
const SPLIT_DEPTH := 5

# a mesh's instance id -> {pieces, round, soft, bends}: its pieces' own frames and boxes, worked out once
var _own := {}
# a thing's node's instance id -> {at, parts}: where each part stood in it last, and the parts handed
var _kept := {}


## Whether [param format] can be sampled: it answers `audit_things()`, or a part of it does (a format made of parts: its `parts`)
## that has something to answer with (its `audits()`, where it says).
static func answers(format: Object) -> bool:
	if format == null:
		return false
	if format.has_method("audit_things"):
		return true
	for p: Variant in _parts(format):
		if (p as Object).has_method("audit_things") \
			and (not (p as Object).has_method("audits") or bool((p as Object).call("audits"))):
			return true
	return false


## What [param format] answers of its things: its own `audit_things()`, else every part's that answers, together.
static func _asked(format: Object) -> Variant:
	if format.has_method("audit_things"):
		return format.call("audit_things")
	var out := {}
	for p: Variant in _parts(format):
		if (p as Object).has_method("audit_things"):
			out.merge((p as Object).call("audit_things"), true)
	return out


static func _parts(format: Object) -> Array:
	var p: Variant = format.get("parts")
	return p if p is Array else []


## Format [param format]'s things, eye and ground at show time [param t], as a [ShowAudit] frame: `{t, eye, things, surfaces}`;
## {} where it answers no audit.
func frame(format: Node, t: float) -> Dictionary:
	if not answers(format):
		return {}
	var out := {"t": t, "things": {}, "surfaces": surfaces_of(format)}
	var eye := eye_of(format)
	if not eye.is_empty():
		out["eye"] = eye
	var asked: Variant = _asked(format)
	if not (asked is Dictionary):
		return out
	for key: Variant in asked:
		var d: Dictionary = asked[key] if asked[key] is Dictionary else {}
		var n: Variant = d.get("node")
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var node: Node3D = n
		var parts := _parts_of(node)
		var box := AABB()
		for i in parts.size():
			var p: Dictionary = parts[i]
			var b: AABB = (p["xf"] as Transform3D) * (p["box"] as AABB)
			box = b if i == 0 else box.merge(b)
		(out["things"] as Dictionary)[String(key)] = {"kind": String(d.get("kind", key)), "xf": _world(node), "box": box,
			"parts": parts,
			"held": bool(d.get("held", false)), "ground": bool(d.get("ground", false)),
			"shown": node.is_visible_in_tree() if node.is_inside_tree() else node.visible}
	return out


## The ground [param format] (or a part of it) answers (`audit_surfaces()`), each surface laid in the world by its node's place:
## `[{name, y, outline, thick}]`.
static func surfaces_of(format: Object) -> Array:
	var asked: Array = []
	if format.has_method("audit_surfaces"):
		asked = format.call("audit_surfaces")
	else:
		for p: Variant in _parts(format):
			if (p as Object).has_method("audit_surfaces"):
				asked.append_array((p as Object).call("audit_surfaces"))
	var out: Array = []
	for d: Dictionary in asked:
		var n: Variant = d.get("node")
		var xf := _world(n) if n is Node3D and is_instance_valid(n) else Transform3D.IDENTITY
		var y := float(d["y"])
		var o := PackedVector2Array()
		for q: Vector2 in (d.get("outline", PackedVector2Array()) as PackedVector2Array):
			var w := xf * Vector3(q.x, y, q.y)
			o.append(Vector2(w.x, w.z))
		out.append({"name": String(d.get("name", "the ground")), "y": (xf * Vector3(0.0, y, 0.0)).y, "outline": o,
			"thick": float(d.get("thick", INF))})
	return out


## The camera [param format]'s stage sees through, as a [ShowAudit] eye: `{xf, near, fov (vertical degrees), aspect}`; {} for
## none.
static func eye_of(format: Node) -> Dictionary:
	var vp := format.get_viewport() if format.is_inside_tree() else null
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null:
		return {}
	var size := vp.get_visible_rect().size
	var aspect := size.x / size.y if size.y > 0.0 else 16.0 / 9.0
	var fov := cam.fov
	if cam.keep_aspect == Camera3D.KEEP_WIDTH:
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(fov) * 0.5) / aspect))
	return {"xf": cam.global_transform, "near": cam.near, "fov": fov, "aspect": aspect}


## Node [param n]'s shown meshes as parts: each `{xf (in n's space), box (in the part's own frame), round, soft, bends}` - the
## same Array as last time where every part stands where it stood.
func _parts_of(n: Node3D) -> Array:
	var at: Array = []
	var seen: Array = []
	for vi in n.find_children("*", "VisualInstance3D", true, false):
		if not (vi is MeshInstance3D or vi is MultiMeshInstance3D) or not _shown_under(vi as Node3D, n):
			continue
		seen.append(vi)
		at.append(_in(vi as Node3D, n))
	var kept: Dictionary = _kept.get(n.get_instance_id(), {})
	if not kept.is_empty() and (kept["seen"] as Array).size() == seen.size():
		var same := true
		for i in seen.size():
			if (kept["seen"] as Array)[i] != seen[i] or not ((kept["at"] as Array)[i] as Transform3D).is_equal_approx(at[i]):
				same = false
				break
		if same:
			return kept["parts"]
	var parts: Array = []
	for i in seen.size():
		var own := _own_of(seen[i] as VisualInstance3D)
		for piece: Variant in own["pieces"]:
			parts.append({"xf": (at[i] as Transform3D) * ((piece as Dictionary)["frame"] as Transform3D),
				"box": (piece as Dictionary)["box"],
				"round": own["round"], "soft": own["soft"], "bends": own["bends"]})
	_kept[n.get_instance_id()] = {"seen": seen, "at": at, "parts": parts}
	return parts


## Mesh [param vi]'s part: each piece of it apart from the rest (a copy of its part: a stand's legs, made as one mesh) with the
## frame its box is tightest in - the mesh's own, the frame its part was made in ([method Props.build]'s `xform`), or its points'
## own axes (a slanted leg's length) - and its box there, cut in two along its length while that leaves much less inside the boxes
## (a cable lying in curves, [method _split]); whether it is a ball, and whether it gives: a fur's strands to what is soft, a
## brush's hairs bending to anything. `{pieces: [{frame, box}], round, soft, bends}`.
func _own_of(vi: VisualInstance3D) -> Dictionary:
	var id := vi.get_instance_id()
	if _own.has(id):
		return _own[id]
	var pieces: Array = []
	for pts: Variant in _pieces(vi):
		var frame := Transform3D.IDENTITY
		var box := _box_in(pts, frame)
		var frames: Array = [_axes_of(pts)]
		if vi.has_meta("xform"):
			frames.push_front(Transform3D((vi.get_meta("xform") as Transform3D).basis.orthonormalized(), Vector3.ZERO))
		for f: Variant in frames:
			var b := _box_in(pts, f)
			if b.get_volume() < box.get_volume() * 0.98:
				frame = f
				box = b
		pieces.append_array(_split(pts, frame, box, 0))
	if pieces.is_empty():
		pieces.append({"frame": Transform3D.IDENTITY, "box": _drawn_box(vi)})
	var shape := String(vi.get_meta("shape", ""))
	if vi.has_meta("fur") and vi.get_parent() != null:
		shape = String(vi.get_parent().get_meta("shape", ""))
	var out := {"pieces": pieces, "round": shape == "ball", "soft": shape == "tuft" or vi.has_meta("fur"), "bends": shape
		== "tuft"}
	_own[id] = out
	return out


## The box [param vi] is drawn in, in its own space: a one-instance multimesh's (a fur's strands, [method Props.build]) worked out
## here from its mesh's box where it stands - the box the graphics card works out, and the one a run with no graphics card (an
## audit run, headless) has, where the renderer's own is empty - else the renderer's.
static func _drawn_box(vi: VisualInstance3D) -> AABB:
	var mm := (vi as MultiMeshInstance3D).multimesh if vi is MultiMeshInstance3D else null
	if mm != null and mm.instance_count == 1 and mm.mesh != null and mm.transform_format == MultiMesh.TRANSFORM_3D:
		return mm.get_instance_transform(0) * mm.mesh.get_aabb()
	return vi.get_aabb()


## Mesh [param vi]'s points in its own space, a set for each piece of it that touches no other (joined where a triangle joins
## them, its corners known by where they are, to a tenth of a millimeter); all of them as one where there are more than [constant
## PIECES_MOST] (a tuft's hairs); none for a multimesh.
static func _pieces(vi: VisualInstance3D) -> Array:
	if not (vi is MeshInstance3D) or (vi as MeshInstance3D).mesh == null:
		return []
	var mesh := (vi as MeshInstance3D).mesh
	var pts := PackedVector3Array()
	var tris := PackedInt32Array()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		if arrays.size() <= Mesh.ARRAY_INDEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var base := pts.size()
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		pts.append_array(v)
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array \
			else PackedInt32Array()
		if idx.is_empty():
			for i in v.size():
				tris.append(base + i)
		else:
			for i in idx:
				tris.append(base + i)
	if pts.is_empty():
		return []
	# each corner by where it is, then joined to every corner of each triangle it is in
	var place := {}
	var up: Array[int] = []
	var node := PackedInt32Array()
	node.resize(pts.size())
	for i in pts.size():
		var key := Vector3i((pts[i] * 10000.0).round())
		if not place.has(key):
			place[key] = up.size()
			up.append(up.size())
		node[i] = int(place[key])
	for t in range(0, tris.size() - 2, 3):
		var a := _root(up, node[tris[t]])
		for k: Variant in [1, 2]:
			var b := _root(up, node[tris[t + k]])
			if a != b:
				up[b] = a
	var by := {}
	for i in pts.size():
		var r := _root(up, node[i])
		if not by.has(r):
			by[r] = []
		(by[r] as Array).append(pts[i])
	if by.size() > PIECES_MOST:
		return [pts]
	return by.values().map(func(piece: Array) -> PackedVector3Array: return PackedVector3Array(piece))


## Points [param pts] (boxed by [param box] in [param frame]) as boxes in that frame: the box cut in two across its longest side
## while the two halves' boxes - each still reaching the cut, so a solid stays whole - hold much less than it does ([constant
## SPLIT_GAIN]), down to [constant SPLIT_LEAST] long or [constant SPLIT_DEPTH] cuts. Each `{frame, box}`.
static func _split(pts: PackedVector3Array, frame: Transform3D, box: AABB, depth: int) -> Array:
	var axis := box.get_longest_axis_index()
	if depth >= SPLIT_DEPTH or box.size[axis] < SPLIT_LEAST or box.get_volume() <= 1e-12:
		return [{"frame": frame, "box": box}]
	var cut := box.get_center()[axis]
	var inv := frame.affine_inverse()
	var lo := PackedVector3Array()
	var hi := PackedVector3Array()
	for p in pts:
		if (inv * p)[axis] <= cut:
			lo.append(p)
		else:
			hi.append(p)
	if lo.is_empty() or hi.is_empty():
		return [{"frame": frame, "box": box}]
	var bl := _box_in(lo, frame)
	var end := bl.end
	end[axis] = maxf(end[axis], cut)
	bl = AABB(bl.position, end - bl.position)
	var bh := _box_in(hi, frame)
	var start := bh.position
	start[axis] = minf(start[axis], cut)
	bh = AABB(start, bh.end - start)
	if bl.get_volume() + bh.get_volume() > box.get_volume() * SPLIT_GAIN:
		return [{"frame": frame, "box": box}]
	return _split(lo, frame, bl, depth + 1) + _split(hi, frame, bh, depth + 1)


## The root of [param i] among [param up], its path made short on the way.
static func _root(up: Array[int], i: int) -> int:
	var r := i
	while up[r] != r:
		r = up[r]
	while up[i] != r:
		var next := up[i]
		up[i] = r
		i = next
	return r


## Points [param pts]' box in frame [param f] (a rotation).
static func _box_in(pts: PackedVector3Array, f: Transform3D) -> AABB:
	var inv := f.affine_inverse()
	var out := AABB(inv * pts[0], Vector3.ZERO)
	for p in pts:
		out = out.expand(inv * p)
	return out


## Points [param pts]' own axes (the eigenvectors of their spread, by Jacobi's turns), as a rotation.
static func _axes_of(pts: PackedVector3Array) -> Transform3D:
	var mean := Vector3.ZERO
	for p in pts:
		mean += p
	mean /= float(pts.size())
	var a := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
	for p in pts:
		var d := p - mean
		for i in 3:
			for j in 3:
				a[i][j] += d[i] * d[j]
	var v := [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
	for _sweep in 10:
		for pq: Variant in [[0, 1], [0, 2], [1, 2]]:
			var p := int(pq[0])
			var q := int(pq[1])
			if absf(float(a[p][q])) < 1e-14:
				continue
			var th := 0.5 * atan2(2.0 * float(a[p][q]), float(a[q][q]) - float(a[p][p]))
			var j := [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
			j[p][p] = cos(th)
			j[q][q] = cos(th)
			j[p][q] = sin(th)
			j[q][p] = -sin(th)
			a = _mul(_mul(_t(j), a), j)
			v = _mul(v, j)
	return Transform3D(Basis(Vector3(v[0][0], v[1][0], v[2][0]), Vector3(v[0][1], v[1][1], v[2][1]),
		Vector3(v[0][2], v[1][2], v[2][2])), Vector3.ZERO)


static func _mul(x: Array, y: Array) -> Array:
	var out := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
	for i in 3:
		for j in 3:
			out[i][j] = float(x[i][0]) * float(y[0][j]) + float(x[i][1]) * float(y[1][j]) + float(x[i][2]) * float(y[2][j])
	return out


static func _t(x: Array) -> Array:
	return [[x[0][0], x[1][0], x[2][0]], [x[0][1], x[1][1], x[2][1]], [x[0][2], x[1][2], x[2][2]]]


## Whether [param vi] is shown, as far up as thing [param n].
static func _shown_under(vi: Node3D, n: Node3D) -> bool:
	var at: Node = vi
	while at != null and at != n:
		if at is Node3D and not (at as Node3D).visible:
			return false
		at = at.get_parent()
	return true


## Where [param v] stands in thing [param n]'s own space, through every node between.
static func _in(v: Node3D, n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = v
	while at != null and at != n and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## Where [param n] stands in the world: its place in the tree, or through every Node3D above it out of one.
static func _world(n: Node3D) -> Transform3D:
	if n.is_inside_tree():
		return n.global_transform
	var xf := n.transform
	var at := n.get_parent()
	while at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf
