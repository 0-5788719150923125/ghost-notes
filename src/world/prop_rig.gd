extends RefCounted
class_name PropRig

## PropRig - a built prop's working parts, played by what its scene feeds it. A scene works a prop only through
## this: its faces, lights and jointed or changing parts found by their `name` ([Props], [Motions]), each part's `runs` worked out
## at a moment of the show with the scene's feeds (the `follow` law), its points where they are as it stands - never by the shapes
## it was handed, so any make of a role (its own, one kept, one refined) is worked the same way.
##
## Made off the tree from what [method Props.build] handed back (a worker builds it); [method pose] touches only the prop's own
## nodes. Its lights come on as it is made (a host that makes no rig never shows them). A part a make lacks is no error: asked
## for, it is null, and fed, nothing moves.

## The built thing's node (what a scene places), and the rest of what [method Props.build] handed back.
var node: Node3D
var built: Dictionary
## Whether a hand holds it now, as its scene's pose last said (what the show audit asks of it, [RigSamples]).
var held := false
var _works: Array = []           # each part as a pose reads it ([_Work])
var _faces := {}                 # a face's name -> its record ([method Props.build]'s `faces`)
var _lights: Array = []          # each {name, node, energy}
var _channels := PackedStringArray(CHANNELS)   # every channel a part has, the built-in ones first, then each `state` a law names
var _light_scale := 1.0          # how strongly its lights throw their light, over what its parts say ([method set_light_scale])
# how much of its power it has: its lights and its glowing parts at that share ([method set_power])
var _power := 1.0
var _glows := {}                 # a glowing material no part works -> its glow as built, found the first time the power changes
var _furs: Array = []            # every fur's strands' material ([method Props._fur]), what a touch is told
var _touched: Array = []         # each slot's touch as [method touch] was last told it
var _order := PackedInt32Array() # a pose's channels in the order its laws first drive them, and their values
var _vals := PackedFloat64Array()

## The channels a part's laws drive, by index: a joint's angle and offset, then the states it shows ([method _apply]).
const CHANNELS := ["angle", "offset", "glow", "shown", "light", "fill", "grow"]
enum { ANGLE, OFFSET, GLOW, SHOWN, LIGHT, FILL, GROW }
enum Joint { NONE, HINGE, SLIDE }


## A working part as a pose reads it, made once from its record: its node, materials and lights, its joint, its laws (each one's
## channel), each channel at rest and as last posed.
class _Work:
	var name := ""
	var node: Node3D
	var w: PartWork
	var kind := ""
	var joint := Joint.NONE
	var axis := Vector3.ZERO
	var pivot := Vector3.ZERO
	var ranged := false
	var span := Vector2.ZERO
	var base := Vector3.ZERO
	var mats: Array = []
	var lights: Array = []        # each its [_Light]
	var rest := Transform3D.IDENTITY
	var runs: Array[ActTrack] = []
	var law_ch := PackedInt32Array()
	var at_rest := PackedFloat64Array()
	var now := PackedFloat64Array()
	var posed := PackedByteArray()


## A light as a pose reads it.
class _Light:
	var node: Light3D
	var energy := 0.0


## The rig of thing [param b], as [method Props.build] (or [method PropMakes.made]) handed it back.
func _init(b: Dictionary) -> void:
	built = b
	node = b.get("node") as Node3D
	_lights = b.get("lights", []) if b.get("lights") is Array else []
	var lit_by := {}
	for wd: Dictionary in (b.get("works", []) if b.get("works") is Array else []):
		var wk := _Work.new()
		wk.node = wd["node"]
		wk.w = PartWork.of(wd["work"])
		wk.name = wk.w.name
		wk.kind = wk.w.joint
		for mi in wk.node.find_children("*", "MeshInstance3D", true, false):
			var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
			if mat != null:
				wk.mats.append(mat)
		for l: Variant in _lights:
			if wk.node.is_ancestor_of((l as Dictionary)["node"]):
				var lt := _Light.new()
				lt.node = (l as Dictionary)["node"]
				lt.energy = float((l as Dictionary)["energy"])
				wk.lights.append(lt)
				lit_by[l] = true
		wk.rest = _in_holder(wk.node)
		match wk.kind:
			"hinge":
				wk.joint = Joint.HINGE
				wk.axis = wk.w.axis
				wk.pivot = wk.w.pivot
			"slide":
				wk.joint = Joint.SLIDE
				wk.axis = wk.w.axis
		wk.ranged = wk.w.has_range
		wk.span = wk.w.range
		wk.base = wk.w.base
		for law in wk.w.runs:
			wk.runs.append(law.copy())
		for law in wk.runs:
			var ch := _channel(wk, law)
			if not ch.is_empty() and not _channels.has(ch):
				_channels.append(ch)
		_works.append(wk)
	for wk: _Work in _works:
		for law in wk.runs:
			var ch := _channel(wk, law)
			wk.law_ch.append(_channels.find(ch) if not ch.is_empty() else -1)
		wk.at_rest.resize(_channels.size())
		wk.now.resize(_channels.size())
		wk.posed.resize(_channels.size())
		for ci in _channels.size():
			wk.at_rest[ci] = _rest_of(wk, _channels[ci])
	for f: Variant in (b.get("faces", []) if b.get("faces") is Array else []):
		var nm := String((f as Dictionary).get("name", ""))
		if not nm.is_empty() and not _faces.has(nm):
			_faces[nm] = f
	# as it starts: each part's own state, and every light that answers to no part lit as written
	for wi in _works.size():
		var wk: _Work = _works[wi]
		var start := wk.w.start
		for ci: Variant in [GLOW, SHOWN, LIGHT]:
			var ch: String = CHANNELS[ci]
			if start.has(ch) or (ci == LIGHT and not wk.lights.is_empty()):
				_apply(wi, ci, float(start.get(ch, 1.0)))
	for l: Variant in _lights:
		if not lit_by.has(l):
			((l as Dictionary)["node"] as Light3D).visible = true
	if node != null:
		for fur in node.find_children("*", "MultiMeshInstance3D", true, false):
			if (fur as GeometryInstance3D).has_meta("fur") and (fur as GeometryInstance3D).material_override != null:
				_furs.append((fur as GeometryInstance3D).material_override)


## Every part at show time [param T], fed [param feeds] (what the scene hands it, by name: a signal's level, a knob's setting, how
## open a lid is): each part's `runs` worked out in turn, each from what the last made of it, as a table's are.
func pose(T: float, feeds := {}) -> void:
	for wi in _works.size():
		var wk: _Work = _works[wi]
		if wk.runs.is_empty():
			continue
		_order.clear()
		_vals.clear()
		for li in wk.runs.size():
			var ci := wk.law_ch[li]
			if ci < 0:
				continue
			var at := _order.find(ci)
			var was := _vals[at] if at >= 0 else wk.at_rest[ci]
			var v := WorkLaws.scalar(wk.runs[li], was, T, 1.0, T, feeds)
			if at >= 0:
				_vals[at] = v
			else:
				_order.append(ci)
				_vals.append(v)
		for k in _order.size():
			_apply(wi, _order[k], _vals[k])


## Whether any part follows a law all the time (`runs`): what [method pose] moves as the show's clock runs.
func moves() -> bool:
	for wk: _Work in _works:
		if not wk.runs.is_empty():
			return true
	return false


## Every light of this make throwing [param k] of what its parts say (a scene's own tuning of it, the Environment card's): kept
## through every pose after.
func set_light_scale(k: float) -> void:
	_light_scale = maxf(k, 0.0)
	var under := {}
	for wi in _works.size():
		var wk: _Work = _works[wi]
		for lt: _Light in wk.lights:
			under[lt.node] = true
		if not wk.lights.is_empty():
			_apply(wi, LIGHT, wk.now[LIGHT] if wk.posed[LIGHT] else wk.at_rest[LIGHT])
	for l: Variant in _lights:
		if not under.has((l as Dictionary)["node"]):
			var ln: Light3D = (l as Dictionary)["node"]
			ln.light_energy = float((l as Dictionary)["energy"]) * _light_scale * _power
			ln.visible = _light_scale * _power > 0.001


## This make with [param k] of its power (0 off, 1 on): every light it has and every part that glows of itself (a power light, a
## lit face its scene hands nothing) at that share of what its parts and its build say - a thing unplugged, or the grid gone down.
## Kept through every pose after.
func set_power(k: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if is_equal_approx(k, _power):
		return
	if _glows.is_empty():
		var worked := {}
		for wk: _Work in _works:
			for m: Variant in wk.mats:
				worked[m] = true
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
			if mat == null or worked.has(mat) or _glows.has(mat):
				continue
			var g: Variant = mat.get_shader_parameter("glow")
			if (g is float or g is int) and float(g) > 0.0:
				_glows[mat] = float(g)
	_power = k
	for mat: Variant in _glows:
		(mat as ShaderMaterial).set_shader_parameter("glow", float(_glows[mat]) * k)
	for wi in _works.size():
		var wk: _Work = _works[wi]
		if wk.posed[GLOW]:
			_apply(wi, GLOW, wk.now[GLOW])
	set_light_scale(_light_scale)


## Whether this make has fur ([constant Props.FUR]) a touch can press.
func furred() -> bool:
	return not _furs.is_empty()


## Its fur touched: touch [param slot] (0 or 1: two hands) at [param at] (a world point), pressed [param depth] meters into the
## fur and swept by [param push] (world, meters) - the strands there pressed flat and laid over, round it parted. A depth of 0
## lets go.
func touch(slot: int, at: Vector3, depth: float, push := Vector3.ZERO) -> void:
	_touched.resize(maxi(_touched.size(), slot + 1))
	_touched[slot] = {"at": at, "depth": depth, "push": push}
	touch_all(_touched.filter(func(x: Variant) -> bool: return x is Dictionary))


## Every fur pressed by [param points] at once (`[{at (world), depth (m), push (world, m)}]`, at most [constant
## Props.TOUCH_MOST]): the fingers on it, and where each just was. None, and it springs back.
func touch_all(points: Array) -> void:
	var tv := PackedVector4Array()
	var pv := PackedVector3Array()
	for p: Variant in points:
		if tv.size() >= Props.TOUCH_MOST:
			break
		var d: Dictionary = p
		if float(d.get("depth", 0.0)) <= 0.0:
			continue
		var at: Vector3 = d["at"]
		tv.append(Vector4(at.x, at.y, at.z, float(d["depth"])))
		pv.append(d.get("push", Vector3.ZERO))
	var n := tv.size()
	tv.resize(Props.TOUCH_MOST)
	pv.resize(Props.TOUCH_MOST)
	press_fur(tv, pv, n)


## Every fur pressed by the first [param n] of [param tv] (each touch's world point, and how deep in meters) swept by [param pv]
## (world, m), both [constant Props.TOUCH_MOST] long: [method touch_all] as its caller laid it out.
func press_fur(tv: PackedVector4Array, pv: PackedVector3Array, n: int) -> void:
	for m: Variant in _furs:
		(m as ShaderMaterial).set_shader_parameter("touches", tv)
		(m as ShaderMaterial).set_shader_parameter("pushes", pv)
		(m as ShaderMaterial).set_shader_parameter("touch_n", n)


## The names of the faces this make has.
func face_names() -> PackedStringArray:
	return PackedStringArray(_faces.keys())


## Face [param name]'s mesh, its picture's to show; null where this make has none.
func face(name: String) -> MeshInstance3D:
	return (_faces[name] as Dictionary)["node"] if _faces.has(name) else null


## Face [param name] as written ([constant Props.SHAPES] `face`: its size, outline, `lit`, `glass`, words...); null where it has
## none.
func face_part(name: String) -> PropPart:
	return (_faces[name] as Dictionary)["part"] if _faces.has(name) else null


## Face [param name]'s size as it stands (meters, the thing's own scale counted), Vector2.ZERO where it has none.
func face_size(name: String) -> Vector2:
	if not _faces.has(name):
		return Vector2.ZERO
	var xf := face_xf(name)
	var s: Vector2 = ((_faces[name] as Dictionary)["part"] as PropPart).size
	return Vector2(s.x * xf.basis.x.length(), s.y * xf.basis.y.length()) * 0.01


## Where face [param name]'s middle is and which way it faces, in the thing's node ([member node]): its x across, y up and z out
## of it, scaled as the thing is. Identity where it has none.
func face_xf(name: String) -> Transform3D:
	if not _faces.has(name):
		return Transform3D.IDENTITY
	var f: Dictionary = _faces[name]
	return _in_node(f["node"]) * (f["xform"] as Transform3D)


## Face [param name] saying [param text] in its own lettering ([FaceWords]) in place of the words it was written with - or made
## to, printed in its hand and ink, where it was written with none. Hands back its words (null where it has no such face).
func say(name: String, text: String) -> FaceWords:
	if not _faces.has(name):
		return null
	var f: Dictionary = _faces[name]
	if not f.has("words"):
		f["words"] = Props.face_words(f["part"], f["xform"], {}, 0, f.get("sheet"))
		(f["node"] as Node).add_child(f["words"])
		Props.bare_lettering(f)
	(f["words"] as FaceWords).say(text)
	return f["words"]


## The working part [param name]'s node (what its joint turns, a whole group's); null where there is none.
func part(name: String) -> Node3D:
	var wi := _named(name)
	return (_works[wi] as _Work).node if wi >= 0 else null


## The joints named [param names] (base first, each on the one before) as [Reach] solves them, about point [param foot_point] of
## this thing: `{joints, tip, foot}` - [param tip] one of its points, `foot` what part [param foot] is of it standing there:
## `{outline, lo, hi}` (x, z; heights), none named and none given. Read as the thing is made, before it is posed (meters); {}
## where a joint or the tip is missing.
func chain(names: PackedStringArray, tip: String, foot := "", foot_point := "foot") -> Dictionary:
	var at: Variant = point(foot_point)
	var off := -(at as Vector3) if at is Vector3 else Vector3.ZERO
	var joints: Array = []
	for n in names:
		var wi := _named(n)
		if wi < 0 or (_works[wi] as _Work).joint == Joint.NONE:
			return {}
		var wk: _Work = _works[wi]
		var xf := Transform3D(Basis.IDENTITY, off) * _in_node(wk.node.get_parent())
		var slide := wk.joint == Joint.SLIDE
		joints.append({"slide": slide, "at": xf * wk.pivot, "axis": xf.basis * wk.axis * 0.01 if slide
			else (xf.basis * wk.axis).normalized(),
			"range": wk.span if wk.ranged else Vector2(-36000, 36000)})
	var end: Variant = point(tip)
	if not (end is Vector3):
		return {}
	var out := {"joints": joints, "tip": (end as Vector3) + off}
	var stands := part(foot) if not foot.is_empty() else null
	if stands != null:
		var pts := Layout.gather(stands, Transform3D(Basis.IDENTITY, off) * _in_node(stands.get_parent()))
		var flat := PackedVector2Array()
		var lo := INF
		var hi := -INF
		for p in pts:
			flat.append(Vector2(p.x, p.z))
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
		out["foot"] = {"outline": Geometry2D.convex_hull(flat), "lo": lo, "hi": hi}
	return out


## Light [param name]'s node (the part it is at named so); null where there is none.
func light(name: String) -> Light3D:
	for l: Variant in _lights:
		if String((l as Dictionary)["name"]) == name:
			return (l as Dictionary)["node"]
	return null


## Every light this make has.
func lights() -> Array:
	return _lights.map(func(l: Dictionary) -> Light3D: return l["node"])


## Part [param name]'s channel [param ch] (`angle`, `offset`, `glow`, `shown`, `light`, `fill`, `grow`) as last posed - or as
## built.
func value(name: String, ch: String) -> float:
	var wi := _named(name)
	if wi < 0:
		return NAN
	var wk: _Work = _works[wi]
	var ci := _channels.find(ch)
	return wk.now[ci] if ci >= 0 and wk.posed[ci] else _rest_of(wk, ch)


## Point [param name] of any working part (its `points`), where it is now in the thing's node (meters); null where there is none.
## Read in its part's node's frame, as the table's work reads it ([WrittenWork]) and the shipped makes are written (a part
## standing off the origin carries its points with it); a make written in the thing's own space is read by [method
## point_in_thing].
func point(name: String) -> Variant:
	for wk: _Work in _works:
		var pts := wk.w.points
		if pts.has(name):
			return _in_node(wk.node) * (pts[name] as Vector3)
	return null


## Point [param name] as the prop language writes it ([method Motions.describe_parts]): in the thing's own space whatever part it
## is on - as built it is where it is written, shifted and sized as the build stood the whole thing on its foot (its holder), and
## it moves as its part has moved since. Where it is now in the thing's node (meters); null where there is none. What an agent
## designs for a role is read so ([RoleDesign]).
func point_in_thing(name: String) -> Variant:
	for wk: _Work in _works:
		var pts := wk.w.points
		if pts.has(name):
			return _in_node(wk.node) * (wk.rest.affine_inverse() * (pts[name] as Vector3))
	return null


## Whether this make has every face named in [param names].
func has_faces(names: Array) -> bool:
	for n: Variant in names:
		if not _faces.has(String(n)):
			return false
	return true


## A rig of its own for a copy of this thing: its node duplicated, every part, face, light and liquid found again in the copy by
## where it stands among its parents' children, and every material its own - one make built once for many of it (a row of phones),
## each copy then told its own words, colors and feeds. Touches no tree.
func copy() -> PropRig:
	var dup := node.duplicate() as Node3D
	for mi in dup.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).material_override != null:
			(mi as MeshInstance3D).material_override = (mi as MeshInstance3D).material_override.duplicate()
	# each copy's fur its own to press (its strands and their roots shared)
	for fur in dup.find_children("*", "MultiMeshInstance3D", true, false):
		if (fur as GeometryInstance3D).has_meta("fur") and (fur as GeometryInstance3D).material_override != null:
			(fur as GeometryInstance3D).material_override = (fur as GeometryInstance3D).material_override.duplicate()
	var b := built.duplicate()
	b["node"] = dup
	b["works"] = (built.get("works", []) as Array).map(func(w: Dictionary) -> Dictionary:
		return {"node": _found(dup, w["node"]), "work": w["work"]})
	b["faces"] = (built.get("faces", []) as Array).map(func(f: Dictionary) -> Dictionary:
		var g := f.duplicate()
		g["node"] = _found(dup, f["node"])
		if f.has("words"):
			g["words"] = _found(dup, f["words"])
		return g)
	b["lights"] = (built.get("lights", []) as Array).map(func(l: Dictionary) -> Dictionary:
		var m := l.duplicate()
		m["node"] = _found(dup, l["node"])
		return m)
	# what burns on it burns by its own wax: its meshes, and each wick's material as the copy wears it
	if not (built.get("wicks", []) as Array).is_empty():
		var worn := {}
		b["meshes"] = (built["meshes"] as Array).map(func(m: MeshInstance3D) -> MeshInstance3D:
			var own := _found(dup, m) as MeshInstance3D
			worn[m.material_override] = own.material_override
			return own)
		b["glows"] = (built.get("glows", []) as Array).map(func(g: Variant) -> Variant: return worn.get(g, g))
	var wet: Variant = built.get("liquids")
	if wet is PropLiquids and is_instance_valid(wet):
		b["liquids"] = (wet as PropLiquids).copy_into(_found(dup, wet) as PropLiquids, func(n: Node) -> Node: return _found(dup, n))
	return PropRig.new(b)


## The node in copy [param dup] that stands where [param n] stands in [member node]: the same child at every step down.
func _found(dup: Node, n: Node) -> Node:
	var steps: Array = []
	var at := n
	while at != null and at != node:
		steps.push_front(at.get_index())
		at = at.get_parent()
	var out := dup
	for i: Variant in steps:
		out = out.get_child(int(i))
	return out


# --- inside ------------------------------------------------------------------------------------------------------------

func _named(name: String) -> int:
	for wi in _works.size():
		if (_works[wi] as _Work).name == name:
			return wi
	return -1


## What law [param law] drives on part [param wk]: a state it names, else its joint's angle or offset.
func _channel(wk: _Work, law: ActTrack) -> String:
	if not law.state.is_empty():
		return law.state
	match wk.kind:
		"hinge":
			return "angle"
		"slide":
			return "offset"
	return ""


## Channel [param ch] of part [param wk] with nothing acting on it: as its `start` says, else as built.
func _rest_of(wk: _Work, ch: String) -> float:
	var start := wk.w.start
	if start.has(ch) and (start[ch] is float or start[ch] is int):
		return float(start[ch])
	return 0.0 if ch in ["angle", "offset", "glow"] else 1.0


## Channel [param ci] of part [param wi] at [param v], shown.
func _apply(wi: int, ci: int, v: float) -> void:
	var wk: _Work = _works[wi]
	wk.now[ci] = v
	wk.posed[ci] = 1
	match ci:
		ANGLE, OFFSET, FILL, GROW:
			wk.node.transform = _joint(wk) * _scale(wk)
		GLOW:
			for m: Variant in wk.mats:
				(m as ShaderMaterial).set_shader_parameter("glow", v * _power)
		SHOWN:
			wk.node.visible = v > 0.5
		LIGHT:
			for lt: _Light in wk.lights:
				lt.node.light_energy = lt.energy * maxf(v, 0.0) * _light_scale * _power
				lt.node.visible = v * _light_scale * _power > 0.001


## Part [param wk]'s joint as it is posed now ([method Motions]: a hinge turned about its pivot, a slide moved along its axis,
## each held to its range): where its node stands in the node it hangs in.
func _joint(wk: _Work) -> Transform3D:
	match wk.joint:
		Joint.HINGE:
			var a := wk.now[ANGLE] if wk.posed[ANGLE] else 0.0
			if wk.ranged:
				a = clampf(a, wk.span.x, wk.span.y)
			var b := Basis(wk.axis, deg_to_rad(a))
			return Transform3D(b, wk.pivot - b * wk.pivot)
		Joint.SLIDE:
			var o := wk.now[OFFSET] if wk.posed[OFFSET] else 0.0
			if wk.ranged:
				o = clampf(o, wk.span.x, wk.span.y)
			return Transform3D(Basis.IDENTITY, wk.axis * o * 0.01)
	return Transform3D.IDENTITY


## Part [param wk] as full and as big as it is posed (about the middle of its base, as a table's are).
func _scale(wk: _Work) -> Transform3D:
	var fill := wk.now[FILL] if wk.posed[FILL] else 1.0
	var grow := wk.now[GROW] if wk.posed[GROW] else 1.0
	if is_equal_approx(fill, 1.0) and is_equal_approx(grow, 1.0):
		return Transform3D.IDENTITY
	var k := maxf(grow, 0.0005)
	return Transform3D(Basis.from_scale(Vector3(k, k * maxf(fill, 0.0005), k)), wk.base) * Transform3D(Basis.IDENTITY, -wk.base)


## Where [param n] stands in the thing's node ([member node]), through every node between. Where [param n] is under the thing's
## holder (the node [method Props.build] shifts onto its foot and sizes): its place as the thing is written, before that shift -
## what a point written in the thing's own space is undone by ([method point_in_thing]).
func _in_holder(n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != node and at is Node3D and at.get_parent() != node:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	# (a part straight under the thing's node, with no holder between: its place is all of it)
	return xf if at != n else _in_node(n)


func _in_node(n: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != node and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf
