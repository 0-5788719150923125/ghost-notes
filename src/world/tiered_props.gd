extends RefCounted
class_name TieredProps

## TieredProps - many copies of one built prop over a world of tiles, each square of tiles drawn as [WorldTiers] say for how small
## it is seen: whole near the camera ([InstancedProps]) and its curves finer still up close, fewer of its faces a little way off,
## those joined and plain farther, a few colored faces about its outline far away, and nothing past that. WHAT A DRAWING MAY LEAVE
## OUT IS WHAT IS NOT SEEN: its outline is moved by no more than a point of the frame at the largest it is seen so. A square is a
## MultiMesh of its own for each, so one behind the camera or out of the frame is left out whole, and which of them is seen is the
## engine's visibility range: nothing is worked out in a frame. EACH DRAWING IS CUT BY WHAT IT WEIGHS ITSELF ([method crowd_of]):
## a square is a draw, and a few faces are no reason for many.
##
## EACH COPY IS HANDED OVER BY ITSELF, at a distance of its own within a band (`band`, shaders/handed_over.gdshaderinc), so no
## line runs where a square ends: both drawings of a square are there while any of its copies may be handed over, and the shaders
## show each copy in one of them. A square's range is only what saves drawing it, so it is never shorter than its copies need: it
## is measured to the middle of the square's box and lengthened by half of it.
##
## NOTHING IS SEEN TO COME OR GO: a copy fades from one drawing to the next, and from its last to nothing, over the seconds the
## eye's trail goes back ([EyeTrail], which whoever shows these ticks; with none they hand over at once). Its shadow goes with it.
##
## THE FAR SHAPE ([method shape_of]) is the prop's outline from the side at a few heights - the ones that lose the least between
## them - joined as a solid, each band the average color of the prop's own faces there: a gable stays a gable, a tree a crown on a
## trunk, a tower its taper, whatever the prop is made of.
##
## A COPY WHOSE PARTS ARE COLORED APART ([member InstancedProps.Copies.parts], up to [constant PARTS_MOST] of them) keeps its
## colors at every distance: each joined face says which of them it is of, and their tints go with the copy as its instance color.
##
## Use: [method joined] and [method shape_of] once a built prop, [method drawn] with its copies; on a worker.
##
## Test: tests/world/tiered_props_unit.gd.

## The metadata of a node of [method drawn]: its materials, `mats`, hand over ([EyeTrail] tells them).
const HANDS := &"hands_over"
## ...how far each of its drawings reaches at each lighter level ([method WorldTiers.eases], as its weight has them), and of a
## node in it which of those it draws or casts the shadow of.
const EASES := &"eases"
const DRAWING := &"drawing"
## ...and, of one whose copies hand over quicker than that, how many of the trail's places they take ([method EyeTrail.of]).
const STEPS := &"steps"
const FAR_SHADER := preload("res://shaders/far_prop.gdshader")
## The most heights a far shape's outline is kept at, and how many it is chosen from.
const RINGS := 7
const LEVELS := 25
## The most parts of a thing colored apart: what a copy's instance color holds.
const PARTS_MOST := 4
## How much of its boxes' corners a thing leaves empty from which its far shape is round (a round one leaves 0.59 of a side's half
## at each; a box none).
const ROUND := 0.6
## A prop of no more triangles than this is its own far shape.
const FEW := 60
## How many triangles a plain drawing is brought near.
const PLAIN_MOST := 420
## A prop of more triangles than this is HEAVY: it is drawn whole only while it is seen large enough for them to be seen ([method
## for_weight]), and its plain drawing, which then takes over nearer, keeps a tenth of them, up to [constant PLAIN_HEAVY], and is
## itself handed over sooner the more it keeps.
const HEAVY := 1500
const PLAIN_HEAVY := 2600
## ...and the most all the copies of one thing are to be, drawn plain: of a great many, each keeps fewer.
const PLAIN_ALL := 600000
## The fewest copies cut apart ([method crowd_of]): each square is a draw of its own.
const CROWD_LEAST := 8
## A surface of more triangles than this is drawn with fewer even whole ([method lighter]), its outline never moved by more than
## [constant MOVED] of its size.
const DENSE := 2000
const MOVED := 0.0022
## How far a curve of a thing drawn `close` may still bow from its faces, and the outline of one drawn `whole` or `half` be moved
## (shares of the thing's longest side): each about half a pixel of a picture 1080 across where it is drawn largest. A rough
## thing's may be moved [constant ROUGHER] times that: its relief is drawn by its material as well.
const CLOSE_BOWS := 0.001
const WHOLE_MOVED := 0.0028
const HALF_MOVED := 0.005
const ROUGHER := 2.5
## How many triangles each of a thing's parts is to come down to drawn `whole` and `half`, and how many times as far its outline
## may be moved for it: more than those are smaller than a pixel there.
const WHOLE_AIM := 2400
const HALF_AIM := 700
const GIVES := 3.0
## The most a rough surface heaves its form up close: a share of the same.
const HEAVED_MOST := 0.02
## A drawing is another than the one before it where it has at least this many times its triangles, or fewer than that share.
const FINER := 1.1
const FEWER := 0.75
## How far each drawing's end is from the one before it at the least.
const APART := 0.85
## The largest a heavy prop is seen, as a share of the frame's height, and drawn plain.
const PLAIN_NEAREST := 0.12
## The uniforms of the prop shader that are a part's own and not its material's ([method merged]); `apart` is how a glowing part's
## copies wander, which a copy seen small never shows.
const OWN_UNIFORMS := ["seed", "dims", "apart"]
## How many heights and directions a mass of leaves is kept at far away ([method _mass_of]).
const MASS_RINGS := 4
const MASS_SIDES := 6
## ...how much of its size the dark middle of it is drawn at, and how large each spray of leaves over that is (a share of how far
## the leaves reach there) where it has none of its own: every other side of every height has one, and the top ([method
## Massed.over]).
const MASS_CORE := 0.7
const SPRAY := 0.78
## How many of a crown's own sprays ([Crown]) its plain drawing and its far shape keep, each as much larger as there are fewer of
## them - up to [constant SPRAY_MOST] of how tall the thing is - and how much of that they need, lying over each other; and the
## least other faces such a plain drawing may keep of its leaves' dark middle, and of what holds them up.
const PLAIN_SPRAYS := 72
const SHAPE_SPRAYS := 16
const SPRAY_COVERS := 0.62
const SPRAY_MOST := 0.34
const PLAIN_LEAFY := 160
## What the dark middle behind sprays is colored by, plain and in the far shape (which shows more of it).
const MIDDLE := Color(0.72, 0.72, 0.72)
const MASS_MIDDLE := Color(0.88, 0.88, 0.88)
## The most light a joined face's color holds in its alpha (a face's own `glow` at the full).
const LIT_MOST := 8.0
## How much of a surface's second color its average has, by the prop shader's kind (stone, wood) and texture (bricks to planks).
const SECOND := {4: 0.35, 6: 0.3, 7: 0.35}
const SECOND_TEX := {10: 0.25, 11: 0.2, 12: 0.2}


## What a mesh of material [param mat] is colored from afar: its color with a share of its second, its own light in the alpha.
static func color_of(mat: ShaderMaterial) -> Color:
	var a: Variant = mat.get_shader_parameter("color")
	var b: Variant = mat.get_shader_parameter("color2")
	var c: Color = a if a is Color else Color(0.7, 0.7, 0.7)
	var kind := int(mat.get_shader_parameter("kind")) if mat.get_shader_parameter("kind") != null else 0
	var tex := int(mat.get_shader_parameter("tex")) if mat.get_shader_parameter("tex") != null else 0
	if b is Color:
		c = c.lerp(b, maxf(float(SECOND.get(kind, 0.0)), float(SECOND_TEX.get(tex, 0.0))))
	var lit: Variant = mat.get_shader_parameter("glow")
	c.a = clampf((float(lit) if lit != null else 0.0) / LIT_MOST, 0.0, 1.0)
	return c


## Built prop [param built]'s faces, three points each, with a normal, a color and whose tint it takes a point: `{verts, normals,
## colors, parts, leafy, sprays}` - 0 the copy's, else which of [param asked] (the parts colored apart), from 1. `leafy` is 1 for
## a point of a mass of leaves, and `sprays` a crown's own ([Crown]), which are in none of the others: each `[foot, tip, half its
## width, its normal, its color, its part, its own number]`.
static func faces_of(built: Dictionary, asked: Array = []) -> Dictionary:
	var of := PackedFloat32Array()
	var by := {}
	for k: Variant in asked:
		by[k] = true
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var leafy := PackedByteArray()
	var sprays: Array[Array] = []
	for m: Dictionary in InstancedProps.meshes_of(built):
		var mesh: Mesh = m["mesh"]
		var xf: Transform3D = m["xform"]
		var turn := xf.basis.inverse().transposed()
		var c := color_of(m["material"])
		# (a window's light is told from a lamp's by its sign)
		if InstancedProps.is_window(m["name"]):
			c.a = -c.a
		var green := InstancedProps.is_leaves(m["name"])
		var slot := float(asked.find(ColorSets.part_for(m["name"], by)) + 1)
		for s in mesh.get_surface_count():
			var arrays := MadeOf.arrays(mesh, s)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array \
				else PackedVector3Array()
			var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array \
				else PackedInt32Array()
			# (a crown of leaves is its core, and each of its sprays told apart: [Crown])
			var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array \
				else PackedVector2Array()
			var many := idx.size() if not idx.is_empty() else v.size()
			var crowned: bool = (m["material"] as ShaderMaterial).get_shader_parameter("leafy") == true
			var feet := PackedVector3Array()
			var tips := PackedVector3Array()
			for i in many:
				var k := idx[i] if not idx.is_empty() else i
				var tag := tags[k].x if crowned and k < tags.size() else 0.0
				if tag >= Crown.SPRAY:
					# (its two faces, one after the other: its foot and its tip are the middles of its ends)
					if tags[k].y < 0.5:
						feet.append(xf * v[k])
					else:
						tips.append(xf * v[k])
					if feet.size() + tips.size() == 6:
						sprays.append(_own_spray(feet, tips, (turn * n[k]).normalized(), c, slot, floorf(tag)))
						feet.clear()
						tips.clear()
					continue
				var core := tag >= Crown.CORE
				leafy.append(1 if core or green else 0)
				verts.append(xf * v[k])
				normals.append((turn * n[k]).normalized() if k < n.size() else Vector3.UP)
				colors.append(c)
				of.append(slot)
	return {"verts": verts, "normals": normals, "colors": colors, "parts": of, "leafy": leafy, "sprays": sprays}


# A crown's spray of corners [param feet] and [param tips] (its two faces', three of one and three of the other) as [method
# faces_of] tells it.
static func _own_spray(feet: PackedVector3Array, tips: PackedVector3Array, n: Vector3, color: Color, part: float, own: float) \
		-> Array:
	var ends: Array[Vector3] = []
	var wide := 0.0
	for e: PackedVector3Array in [feet, tips]:
		var a := e[0]
		var b := a
		for p in e:
			b = p if p.distance_squared_to(a) > b.distance_squared_to(a) else b
		ends.append((a + b) * 0.5)
		wide = maxf(wide, a.distance_to(b) * 0.5)
	return [ends[0], ends[1], wide, n, color, part, own]


## A mesh of those: its colors its CUSTOM0 and whose tint each takes its UV, a copy's instance color left free to carry tints.
##
## Where [param leafy] marks a point it is of a mass of leaves, its UV's y 1: drawn broken as leaves are. [param sprays] and
## [param twigs], where there are any, are each point's place on a spray of them and the way that lies ([method Massed.spray]).
static func _mesh(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, parts: PackedFloat32Array,
		leafy := PackedByteArray(), sprays := PackedFloat32Array(), twigs := PackedFloat32Array()) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var own := PackedFloat32Array()
	own.resize(verts.size() * 4)
	var uv := PackedVector2Array()
	uv.resize(verts.size())
	for i in verts.size():
		own[i * 4] = colors[i].r
		own[i * 4 + 1] = colors[i].g
		own[i * 4 + 2] = colors[i].b
		own[i * 4 + 3] = colors[i].a
		uv[i] = Vector2(parts[i], float(leafy[i]) if i < leafy.size() else 0.0)
	arrays[Mesh.ARRAY_CUSTOM0] = own
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if not sprays.is_empty():
		arrays[Mesh.ARRAY_CUSTOM1] = sprays
		arrays[Mesh.ARRAY_CUSTOM2] = twigs
	var out := ArrayMesh.new()
	if verts.size() >= 3:
		var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		if not sprays.is_empty():
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
	return out


## Faces [param f] ([method faces_of]) as one mesh: the `plain` drawing.
static func joined(f: Dictionary) -> ArrayMesh:
	return _mesh(f["verts"], f["normals"], f["colors"], f["parts"], f.get("leafy", PackedByteArray()))


## Faces [param f] as the `plain` drawing of a thing of [param weighs] triangles: joined, no more of them than are seen, and over
## those [constant PLAIN_SPRAYS] of its crowns' own sprays, each turned to whoever looks.
static func plain_of(f: Dictionary, weighs: int, copies := 1) -> ArrayMesh:
	var own: Array = f.get("sprays", [])
	var most := plain_most(weighs, copies)
	if own.is_empty():
		return Thinned.of(joined(f), most)
	var m := Massed.new()
	# (what holds the leaves up and the dark behind them are thinned apart, so neither is lost to the other)
	for green: bool in [false, true]:
		var some := _only(f, green)
		if (some["verts"] as PackedVector3Array).is_empty():
			continue
		m.mesh_of(MadeOf.arrays(Thinned.of(joined(some), maxi(most / 2, PLAIN_LEAFY)), 0), MIDDLE if green else Color.WHITE)
	m.own_sprays(own, PLAIN_SPRAYS)
	return m.mesh()


# Those of faces [param f] that are of a mass of leaves, where [param green], or that are not.
static func _only(f: Dictionary, green: bool) -> Dictionary:
	var leafy: PackedByteArray = f["leafy"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var p := PackedFloat32Array()
	var l := PackedByteArray()
	for i in leafy.size():
		if (leafy[i] != 0) == green:
			v.append((f["verts"] as PackedVector3Array)[i])
			n.append((f["normals"] as PackedVector3Array)[i])
			c.append((f["colors"] as PackedColorArray)[i])
			p.append((f["parts"] as PackedFloat32Array)[i])
			l.append(leafy[i])
	return {"verts": v, "normals": n, "colors": c, "parts": p, "leafy": l}


## Faces [param f] as a few about their outline: the `shape` drawing.
static func shape_of(f: Dictionary) -> ArrayMesh:
	var v: PackedVector3Array = f["verts"]
	var colors: PackedColorArray = f["colors"]
	var parts: PackedFloat32Array = f["parts"]
	if _leaves_of(f) * 3 > v.size() or not (f.get("sprays", []) as Array).is_empty():
		return _mass_of(f)
	if v.size() <= FEW * 3:
		return joined(f)
	var lo := v[0]
	var hi := v[0]
	for p in v:
		lo = lo.min(p)
		hi = hi.max(p)
	var tall := maxf(hi.y - lo.y, 1e-5)
	# its outline at each of many heights, from side to side and from back to front
	var outline: Array[Vector4] = []
	for k in LEVELS:
		outline.append(Vector4(INF, -INF, INF, -INF))
	for t in v.size() / 3:
		for e in 3:
			var a := v[t * 3 + e]
			var b := v[t * 3 + (e + 1) % 3]
			var ka := (a.y - lo.y) / tall * float(LEVELS - 1)
			var kb := (b.y - lo.y) / tall * float(LEVELS - 1)
			if ka > kb:
				var sw := a
				a = b
				b = sw
				var sk := ka
				ka = kb
				kb = sk
			for k in range(maxi(ceili(ka - 0.02), 0), mini(floori(kb + 0.02), LEVELS - 1) + 1):
				var p := a.lerp(b, clampf((float(k) - ka) / maxf(kb - ka, 1e-6), 0.0, 1.0)) if kb - ka > 1e-5 else a
				var flat := b if kb - ka <= 1e-5 else p
				var o := outline[k]
				outline[k] = Vector4(minf(o.x, minf(p.x, flat.x)), maxf(o.y, maxf(p.x, flat.x)), minf(o.z, minf(p.z, flat.z)),
					maxf(o.w, maxf(p.z, flat.z)))
	# (a height nothing crosses is between two parts: as the one under it)
	for k in range(1, LEVELS):
		if outline[k].x > outline[k].y:
			outline[k] = outline[k - 1]
	for k in range(LEVELS - 2, -1, -1):
		if outline[k].x > outline[k].y:
			outline[k] = outline[k + 1]
	var kept: Array[int] = [0, LEVELS - 1]
	while kept.size() < RINGS:
		var worst := 0.0
		var at := -1
		for s in kept.size() - 1:
			for k in range(kept[s] + 1, kept[s + 1]):
				var line := outline[kept[s]].lerp(outline[kept[s + 1]], float(k - kept[s]) / float(kept[s + 1] - kept[s]))
				var off := (outline[k] - line).abs()
				var miss := maxf(maxf(off.x, off.y), maxf(off.z, off.w))
				if miss > worst:
					worst = miss
					at = k
		if at < 0 or worst < tall * 0.015:
			break
		kept.append(at)
		kept.sort()
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_c := PackedColorArray()
	var out_p := PackedFloat32Array()
	# (a round thing has no corners: a cap drawn as a box turns into a tent as it recedes)
	var cuts := _corners(v, outline, lo.y, tall)
	if not cuts.is_empty():
		_rounded(v, colors, parts, outline, cuts, kept, lo.y, tall, out_v, out_n, out_c, out_p)
		return _mesh(out_v, out_n, out_c, out_p)
	for s in kept.size() - 1:
		var from := lo.y + tall * float(kept[s]) / float(LEVELS - 1)
		var to := lo.y + tall * float(kept[s + 1]) / float(LEVELS - 1)
		var sides := _band(v, colors, parts, from, to, false)
		var a := _ring(outline[kept[s]], from)
		var b := _ring(outline[kept[s + 1]], to)
		for i in 4:
			var j := (i + 1) % 4
			_quad(a[i], a[j], b[j], b[i], sides, out_v, out_n, out_c, out_p)
	var top := _ring(outline[LEVELS - 1], hi.y)
	_quad(top[0], top[1], top[2], top[3], _band(v, colors, parts, hi.y - tall * 0.3, hi.y, true), out_v, out_n, out_c, out_p)
	return _mesh(out_v, out_n, out_c, out_p)


# How much of each corner of [param outline]'s boxes, by height, faces [param v] leave empty ([method _ring]'s corners in order:
# how far in along either side), where that is about as much as a round thing leaves; none for one with corners of its own.
static func _corners(v: PackedVector3Array, outline: Array[Vector4], low: float, tall: float) -> Array[Vector4]:
	var most: Array[Vector4] = []
	for k in LEVELS:
		most.append(Vector4(-INF, -INF, -INF, -INF))
	for t in v.size() / 3:
		for e in 3:
			var a := v[t * 3 + e]
			var b := v[t * 3 + (e + 1) % 3]
			var ka := (a.y - low) / tall * float(LEVELS - 1)
			var kb := (b.y - low) / tall * float(LEVELS - 1)
			for k in range(maxi(ceili(minf(ka, kb) - 0.02), 0), mini(floori(maxf(ka, kb) + 0.02), LEVELS - 1) + 1):
				var p := a.lerp(b, clampf((float(k) - ka) / (kb - ka), 0.0, 1.0)) if absf(kb - ka) > 1e-5 else a
				for q: Vector3 in ([p] if absf(kb - ka) > 1e-5 else [a, b]):
					var m := most[k]
					most[k] = Vector4(maxf(m.x, q.z - q.x), maxf(m.y, q.x + q.z), maxf(m.z, q.x - q.z), maxf(m.w, -q.x - q.z))
	var out: Array[Vector4] = []
	var empty := 0.0
	var whole := 0.0
	for k in LEVELS:
		var o := outline[k]
		var m := most[k]
		var side := minf(o.y - o.x, o.w - o.z)
		if m.x == -INF or side <= 0.0:
			# (a pole has none: more cut off than there is turns its ring inside out)
			out.append(out[k - 1].clamp(Vector4.ZERO, Vector4.ONE * maxf(side, 0.0) * 0.5) if k > 0 else Vector4.ZERO)
			continue
		# (a corner's own `z - x`, `x + z`, `x - z`, `-x - z`, less the most any point has)
		var cut := (Vector4(o.w - o.x, o.y + o.w, o.y - o.z, -o.x - o.z) - m).clamp(Vector4.ZERO, Vector4.ONE * side * 0.5)
		out.append(cut)
		var wide := (o.y - o.x) + (o.w - o.z)
		empty += (cut.x + cut.y + cut.z + cut.w) * wide
		whole += side * wide
	if whole <= 0.0 or empty / whole <= ROUND:
		out.clear()
	return out


# A ring of eight round box [param o] at height [param y], its corners cut in by [param cut] ([method _corners]).
static func _ring_cut(o: Vector4, cut: Vector4, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(o.x, y, o.w - cut.x), Vector3(o.x + cut.x, y, o.w), Vector3(o.y - cut.y, y, o.w),
		Vector3(o.y, y, o.w - cut.y), Vector3(o.y, y, o.z + cut.z), Vector3(o.y - cut.z, y, o.z), Vector3(o.x + cut.w, y, o.z),
		Vector3(o.x, y, o.z + cut.w)])


# The faces of a round thing between each two of its [param kept] heights, shaded smoothly round it, and its top.
static func _rounded(v: PackedVector3Array, colors: PackedColorArray, parts: PackedFloat32Array, outline: Array[Vector4],
		cuts: Array[Vector4], kept: Array[int], low: float, tall: float, out_v: PackedVector3Array, out_n: PackedVector3Array,
		out_c: PackedColorArray, out_p: PackedFloat32Array) -> void:
	for s in kept.size() - 1:
		var from := low + tall * float(kept[s]) / float(LEVELS - 1)
		var to := low + tall * float(kept[s + 1]) / float(LEVELS - 1)
		var band := _band(v, colors, parts, from, to, false)
		var a := _ring_cut(outline[kept[s]], cuts[kept[s]], from)
		var b := _ring_cut(outline[kept[s + 1]], cuts[kept[s + 1]], to)
		var way := PackedVector3Array()
		for i in 8:
			var j := (i + 1) % 8
			way.append(((b[j] - a[i]).cross(b[i] - a[j])).normalized())
		for i in 8:
			var j := (i + 1) % 8
			var at_i := (way[i] + way[(i + 7) % 8]).normalized()
			var at_j := (way[i] + way[j]).normalized()
			for t: Array in [[a[i], b[j], a[j], at_i, at_j, at_j], [a[i], b[i], b[j], at_i, at_i, at_j]]:
				if ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).length() < 1e-12:
					continue
				for k in 3:
					out_v.append(t[k])
					out_n.append(t[k + 3])
					out_c.append(band[0])
					out_p.append(band[1])
	var top := _ring_cut(outline[LEVELS - 1], cuts[LEVELS - 1], low + tall)
	var over := _band(v, colors, parts, low + tall * 0.7, low + tall, true)
	for i in range(1, 7):
		_quad(top[0], top[i], top[i + 1], top[0], over, out_v, out_n, out_c, out_p)


## The far shape of a thing mostly leaves, faces [param f]: how far out they reach at a few heights, in a few directions, round
## the middle of each - a treetop stays round and a fir a fir - on a trunk of a few faces where something holds them up.
static func _mass_of(f: Dictionary) -> ArrayMesh:
	var v: PackedVector3Array = (f["verts"] as PackedVector3Array).duplicate()
	var leafy: PackedByteArray = (f["leafy"] as PackedByteArray).duplicate()
	var colors: PackedColorArray = (f["colors"] as PackedColorArray).duplicate()
	var parts: PackedFloat32Array = (f["parts"] as PackedFloat32Array).duplicate()
	var own: Array = f.get("sprays", [])
	# (a crown reaches as far as its sprays' tips)
	for s: Array in own:
		v.append(s[1])
		leafy.append(1)
		colors.append(s[4])
		parts.append(s[5])
	var low := INF
	var high := -INF
	var foot := INF
	var tint := Color.BLACK
	var many := 0
	var of := 0.0
	var bark := Color.BLACK
	var barks := 0
	var bark_of := 0.0
	for i in v.size():
		foot = minf(foot, v[i].y)
		if leafy[i] != 0:
			low = minf(low, v[i].y)
			high = maxf(high, v[i].y)
			tint += colors[i]
			of = parts[i]
			many += 1
		else:
			bark += colors[i]
			bark_of = parts[i]
			barks += 1
	tint /= float(maxi(many, 1))
	var tall := maxf(high - low, 1e-5)
	# the middle of the leaves at each height, and how far they reach from it each way
	var mids := PackedVector2Array()
	var counts := PackedInt32Array()
	mids.resize(MASS_RINGS)
	counts.resize(MASS_RINGS)
	for i in v.size():
		if leafy[i] != 0:
			var k := clampi(int((v[i].y - low) / tall * float(MASS_RINGS)), 0, MASS_RINGS - 1)
			mids[k] += Vector2(v[i].x, v[i].z)
			counts[k] += 1
	for k in MASS_RINGS:
		mids[k] = mids[k] / float(counts[k]) if counts[k] > 0 else (mids[k - 1] if k > 0 else Vector2.ZERO)
	var far := PackedFloat32Array()
	far.resize(MASS_RINGS * MASS_SIDES)
	for i in v.size():
		if leafy[i] == 0:
			continue
		var k := clampi(int((v[i].y - low) / tall * float(MASS_RINGS)), 0, MASS_RINGS - 1)
		var d := Vector2(v[i].x, v[i].z) - mids[k]
		var side := posmod(roundi(d.angle() / TAU * float(MASS_SIDES)), MASS_SIDES)
		far[k * MASS_SIDES + side] = maxf(far[k * MASS_SIDES + side], d.length())
	var rings: Array[PackedVector3Array] = []
	for k in MASS_RINGS:
		var ring := PackedVector3Array()
		var mean := 0.0
		for s in MASS_SIDES:
			mean += far[k * MASS_SIDES + s] / float(MASS_SIDES)
		for s in MASS_SIDES:
			var a := TAU * float(s) / float(MASS_SIDES)
			var r := maxf(far[k * MASS_SIDES + s], mean * 0.7)
			ring.append(Vector3(mids[k].x + cos(a) * r, low + tall * (float(k) + 0.5) / float(MASS_RINGS), mids[k].y + sin(a)
				* r))
		rings.append(ring)
	var m := Massed.new()
	var whole_mid := Vector3(mids[MASS_RINGS / 2].x, low + tall * 0.45, mids[MASS_RINGS / 2].y)
	var top := Vector3(mids[MASS_RINGS - 1].x, high, mids[MASS_RINGS - 1].y)
	var under := Vector3(mids[0].x, low, mids[0].y)
	var put := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var tri := [a, b, c] if (b - a).cross(c - a).dot((a + b + c) / 3.0 - whole_mid) <= 0.0 else [a, c, b]
		for p: Vector3 in tri:
			m.point(whole_mid + (p - whole_mid) * MASS_CORE, (p - whole_mid).normalized(), tint
				* (MASS_MIDDLE if not own.is_empty() else Color.WHITE), of, 1)
	for s in MASS_SIDES:
		var t := (s + 1) % MASS_SIDES
		put.call(rings[0][s], rings[0][t], under)
		put.call(rings[MASS_RINGS - 1][s], rings[MASS_RINGS - 1][t], top)
		for k in MASS_RINGS - 1:
			put.call(rings[k][s], rings[k][t], rings[k + 1][t])
			put.call(rings[k][s], rings[k + 1][t], rings[k + 1][s])
	if barks > 0 and low - foot > tall * 0.04:
		bark /= float(barks)
		var r := tall * 0.035
		for s in 3:
			var a := TAU * float(s) / 3.0
			var b := TAU * float(s + 1) / 3.0
			var n := Vector3(cos((a + b) * 0.5), 0.0, sin((a + b) * 0.5))
			var q := [Vector3(cos(a) * r, foot, sin(a) * r), Vector3(cos(b) * r, foot, sin(b) * r),
				Vector3(cos(b) * r, low + tall * 0.2, sin(b) * r), Vector3(cos(a) * r, low + tall * 0.2, sin(a) * r)]
			for p: Vector3 in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				m.point(p, n, bark, bark_of, 0)
	if not own.is_empty():
		m.own_sprays(own, SHAPE_SPRAYS)
		return m.mesh()
	for k in MASS_RINGS:
		for s in MASS_SIDES:
			if (s + k) % 2 == 0:
				var at := rings[k][s]
				var reach := maxf(Vector2(at.x - mids[k].x, at.z - mids[k].y).length(), tall * 0.12)
				m.over(at, reach * SPRAY, whole_mid, tint, of)
	var crown := (rings[MASS_RINGS - 1][0].distance_to(rings[MASS_RINGS - 1][MASS_SIDES / 2])) * 0.5
	m.over(top, maxf(crown, tall * 0.12) * SPRAY, whole_mid, tint, of)
	return m.mesh()


## Points put together for a far drawing with sprays of leaves over it ([method TieredProps._mesh]'s lists).
class Massed:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var p := PackedFloat32Array()
	var l := PackedByteArray()
	var on := PackedFloat32Array()       # a point's place on its spray (across, along), half the spray's width, its number
	var twigs := PackedFloat32Array()    # ...and the way that lies and how long it is

	func point(at: Vector3, normal: Vector3, color: Color, part: float, leafy: int) -> void:
		v.append(at)
		n.append(normal)
		c.append(color)
		p.append(part)
		l.append(leafy)

	## Every point of a joined mesh's [param arrays] ([method TieredProps._mesh]), its colors by [param shade].
	func mesh_of(arrays: Array, shade: Color) -> void:
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var own: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
		var told: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array \
			else PackedInt32Array(range(at.size()))
		for k in idx:
			point(at[k], normals[k], Color(own[k * 4], own[k * 4 + 1], own[k * 4 + 2], own[k * 4 + 3]) * shade, told[k].x,
				int(told[k].y))

	## A spray from [param foot] to [param tip]: two faces all at one point, spread along its twig toward whoever looks by the
	## shader (far_prop.gdshader), which cuts the leaves out of it. Its UV's y is 2.
	func spray(foot: Vector3, tip: Vector3, wide: float, normal: Vector3, color: Color, part: float, own: float) -> void:
		on.resize(v.size() * 4)
		twigs.resize(v.size() * 4)
		var twig := tip - foot
		for q: Vector2 in [Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(1, 0)]:
			point((foot + tip) * 0.5, normal, color, part, 2)
			on.append_array(PackedFloat32Array([q.x * Crown.SHEET_ACROSS, q.y, wide, own]))
			twigs.append_array(PackedFloat32Array([twig.x, twig.y, twig.z, 0.0]))

	## One over a mass about [param mid] that has none of its own, its tip at [param at], [param reach] across its half.
	func over(at: Vector3, reach: float, mid: Vector3, color: Color, part: float) -> void:
		var out := (at - mid).normalized()
		var twig := (out + Vector3.UP * 0.4).normalized() * reach * 2.2
		spray(at - twig, at, reach, out, color, part, Crown.SPRAY + float(v.size() / 6 % int(Crown.OWN)))

	## [param most] of a crown's own ([method TieredProps.faces_of]), the outermost of each run of them, their tips where they
	## were and each as much larger as they are fewer, a fir's by how far out it is: small at its top, long at its foot.
	func own_sprays(own: Array, most: int) -> void:
		var box := AABB(own[0][1], Vector3.ZERO)
		for s: Array in own:
			box = box.expand(s[1])
		var many := mini(most, own.size())
		var by := maxf(sqrt(float(own.size()) / float(many)) * SPRAY_COVERS, 1.0)
		for i in many:
			var s: Array = own[int(float(i) * float(own.size()) / float(many))]
			for k in range(int(float(i) * float(own.size()) / float(many)), int(float(i + 1) * float(own.size()) / float(many))):
				s = own[k] if _out_by(own[k][1], box) > _out_by(s[1], box) else s
			var twig: Vector3 = s[1] - s[0]
			var larger := clampf(box.size[box.size.max_axis_index()] * SPRAY_MOST / maxf(twig.length(), 1e-6), 1.0, by)
			if float(s[6]) >= Crown.NEEDLES:
				larger *= lerpf(0.4, 1.25, clampf(_out_by(s[1], box) / maxf(box.size.x, box.size.z) * 2.0, 0.0, 1.0))
			spray(s[1] - twig * larger, s[1], float(s[2]) * larger, s[3], s[4], s[5], s[6])

	static func _out_by(at: Vector3, box: AABB) -> float:
		return Vector2(at.x - box.get_center().x, at.z - box.get_center().z).length()

	func mesh() -> ArrayMesh:
		on.resize(v.size() * 4)
		twigs.resize(v.size() * 4)
		return TieredProps._mesh(v, n, c, p, l, on, twigs)


## How many of faces [param f]'s points are of a mass of leaves.
static func _leaves_of(f: Dictionary) -> int:
	return (f.get("leafy", PackedByteArray()) as PackedByteArray).count(1)


## Meshes [param meshes] ([method InstancedProps.meshes_of]) with those of one material, standing one way, made one: a house of
## forty parts in five materials is five draws. A part's own seed and size, which its material's uniforms say, go with its points
## (CUSTOM1; the shader's `merged`).
static func merged(meshes: Array[Dictionary]) -> Array[Dictionary]:
	var groups := {}
	for m: Dictionary in meshes:
		var mat := m["material"] as ShaderMaterial
		var mesh := m["mesh"] as ArrayMesh
		if mesh == null or mesh.get_surface_count() != 1:
			groups[groups.size()] = [m]
			continue
		var told: Array = [m["name"], m["xform"], mat.shader, mesh.surface_get_format(0) & ~Mesh.ARRAY_FORMAT_INDEX]
		# (read off its code: a worker that asks the shader waits a frame for the answer)
		for u in PropBuilds._uniforms_of(mat.shader.code):
			if not u in OWN_UNIFORMS:
				told.append(mat.get_shader_parameter(u))
		if not groups.has(told):
			groups[told] = []
		(groups[told] as Array).append(m)
	var out: Array[Dictionary] = []
	for k: Variant in groups:
		var of: Array = groups[k]
		out.append(of[0] if of.size() == 1 else _as_one(of))
	return out


## Meshes [param meshes] ([method merged]) of a thing [param longest] m long as it is drawn seen `close`, `whole` or `half`:
## `{way: [the same, each of its own mesh]}`. A spray's sheet of leaves ([Crown]) can lose no corner. [param close]: whether any
## is ever seen so near, where not it is as whole.
##
## All of them are cut down from one, the finest it has, each until its outline moves more than is seen at the largest it is drawn
## so.
static func near_ways(meshes: Array[Dictionary], longest: float, close := true) -> Dictionary:
	var out := {"close": [], "whole": [], "half": []}
	for m in meshes:
		var mesh := m["mesh"] as ArrayMesh
		var sheets: bool = (m["material"] as ShaderMaterial).get_shader_parameter("leafy") == true
		# (every drawing is cut down from the finest there is, so one far off is as round as one near by)
		var fine := mesh if sheets else _fine(mesh, m["material"] as ShaderMaterial, longest)
		var least := longest * (ROUGHER if Props.heave_of(m["material"] as ShaderMaterial).x > 0.0 else 1.0)
		var whole := mesh if sheets else lighter(fine, least * WHOLE_MOVED, FEW, WHOLE_AIM)
		var by := {"close": whole if sheets or not close else lighter(fine, longest * CLOSE_BOWS, FEW),
			"whole": whole,
			"half": mesh if sheets else lighter(fine, least * HALF_MOVED, FEW, HALF_AIM)}
		for way: String in by:
			var one := m
			if by[way] != mesh:
				one = m.duplicate()
				one["mesh"] = by[way]
			(out[way] as Array).append(one)
	return out


# Mesh [param mesh] of a thing [param longest] m long as finely as it is ever cut: its curves cut finer, and where [param mat] is
# rough, heaved.
static func _fine(mesh: ArrayMesh, mat: ShaderMaterial, longest: float) -> ArrayMesh:
	var light := lighter(mesh, longest * CLOSE_BOWS, FEW)
	var heave := Props.heave_of(mat)
	if heave.x > longest * CLOSE_BOWS and mat.get_shader_parameter("rest_space") != true:
		return Heaved.mesh_of(light, minf(heave.x, longest * HEAVED_MOST), heave.y)
	return Rounded.mesh_of(light, longest * CLOSE_BOWS)


## Mesh [param mesh] with the triangles left out that nobody would miss: a modeled lump is cut as finely where it is flat as where
## it turns. No point of its outline moves by more than [param most] (m; 0: [constant MOVED] of it). Itself, where it has no more
## than [param few] or is of more than one surface. [param aim]: how many triangles it is to come down to where that takes no more
## than [constant GIVES] times as much (0: none).
static func lighter(mesh: ArrayMesh, most := 0.0, few := DENSE, aim := 0) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() != 1:
		return mesh
	var arrays := MadeOf.arrays(mesh, 0).duplicate()
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array \
		else PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	if index.size() <= few * 3:
		return mesh
	arrays[Mesh.ARRAY_INDEX] = index
	# (how its own points are packed: the bits over the arrays' own)
	var flags := mesh.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM_BASE << Mesh.ARRAY_FORMAT_CUSTOM_BASE
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)
	made.generate_lods(60.0, 25.0, [])
	if most <= 0.0:
		most = mesh.get_aabb().size.length() * MOVED
	var found := false
	for k in made.get_surface_lod_count(0):
		var moved := made.get_surface_lod_size(0, k)
		if moved > most and (moved > most * GIVES or (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= aim * 3):
			break
		arrays[Mesh.ARRAY_INDEX] = made.get_surface_lod_indices(0, k)
		found = true
	if not found:
		return mesh
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
	return out


static func _as_one(of: Array) -> Dictionary:
	var first: Dictionary = of[0]
	var all: Array = []
	all.resize(Mesh.ARRAY_MAX)
	var own := PackedFloat32Array()
	var index := PackedInt32Array()
	for m: Dictionary in of:
		var mat := m["material"] as ShaderMaterial
		var arrays := MadeOf.arrays(m["mesh"] as ArrayMesh, 0)
		var n := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var from := own.size() / 4
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array \
			else PackedInt32Array()
		if idx.is_empty():
			for i in n:
				index.append(from + i)
		for i in idx:
			index.append(from + i)
		for a in Mesh.ARRAY_MAX:
			if a == Mesh.ARRAY_INDEX or arrays[a] == null:
				continue
			all[a] = arrays[a] if all[a] == null else all[a] + arrays[a]
		var seed: Variant = mat.get_shader_parameter("seed")
		var dims: Variant = mat.get_shader_parameter("dims")
		var size: Vector2 = dims if dims is Vector2 else Vector2(20.0, 10.0)
		for i in n:
			own.append(float(seed) if seed != null else 0.0)
			own.append(size.x)
			own.append(size.y)
			own.append(0.0)
	all[Mesh.ARRAY_CUSTOM1] = own
	all[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	var flags := 0
	for a: int in [0, 1]:
		if all[Mesh.ARRAY_CUSTOM0 + a] != null:
			flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + a * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all, [], {}, flags)
	MadeOf.tell(mesh, [Mesh.PRIMITIVE_TRIANGLES, all, flags])
	var mat := PropBuilds.material_copy(first["material"] as ShaderMaterial) as ShaderMaterial
	mat.set_shader_parameter("merged", true)
	return {"mesh": mesh, "material": mat, "xform": first["xform"], "name": first["name"]}


## What a coin's far drawings are told, by the uniforms of far_prop.gdshader, so its faces are struck there as they are near by;
## {} for a thing whose meshes [param meshes] are none's ([constant Props.TEXTURES] `struck`), or more than a coin.
static func struck_of(meshes: Array[Dictionary]) -> Dictionary:
	if meshes.size() != 1:
		return {}
	var mat := meshes[0]["material"] as ShaderMaterial
	var tex := int(mat.get_shader_parameter("tex")) if mat != null and mat.get_shader_parameter("tex") != null else 0
	if tex != int(Props.TEXTURES["struck"]["code"]) and tex != int(Props.TEXTURES["struck_ring"]["code"]):
		return {}
	var arrays := MadeOf.arrays(meshes[0]["mesh"] as Mesh, 0)
	var own: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0] if arrays[Mesh.ARRAY_CUSTOM0] is PackedFloat32Array \
		else PackedFloat32Array()
	var part: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM1] if arrays[Mesh.ARRAY_CUSTOM1] is PackedFloat32Array \
		else PackedFloat32Array()
	var seed: Variant = part[0] if mat.get_shader_parameter("merged") == true and not part.is_empty() \
		else mat.get_shader_parameter("seed")
	return {"struck_wide": mat.get_shader_parameter("tex_size"), "struck_hole": tex == int(Props.TEXTURES["struck_ring"]["code"]),
		"struck_adds": (own[3] if own.size() > 3 else 0.0) + (float(seed) if seed != null else 0.0) * 0.6180339,
		"struck_second": mat.get_shader_parameter("color2")}


## How many triangles the plain drawing of a thing of [param triangles] keeps ([method plain_of]).
static func plain_most(triangles: int, copies := 1) -> int:
	return mini(clampi(triangles / 10, PLAIN_MOST, PLAIN_HEAVY), maxi(PLAIN_ALL / maxi(copies, 1), PLAIN_MOST))


## Tiers [param tiers] for a prop of [param triangles]: a heavy one's last worked drawing (of [param near] triangles) handed over
## sooner, as its triangles grow smaller than what is seen of them - four times as many, twice as large - and its plain one to its
## far shape by the same law, as many more triangles as that keeps than a light one's. Each is still drawn before the next is.
static func for_weight(tiers: Dictionary, triangles: int, copies := 1, near := 0) -> Dictionary:
	near = near if near > 0 else triangles
	if near <= HEAVY and triangles <= HEAVY:
		return tiers
	var out := tiers.duplicate()
	var draws: Array = []
	var worked := -1
	for row: Dictionary in tiers["draws"]:
		worked += int(not String(row["draw"]) in ["plain", "shape"])
	for n in (tiers["draws"] as Array).size():
		var row: Dictionary = tiers["draws"][n]
		var until := float(row["until"])
		if n == worked and near > HEAVY:
			until = maxf(until, minf(until * sqrt(float(near) / HEAVY), PLAIN_NEAREST))
		elif String(row["draw"]) == "plain" and plain_most(triangles, copies) > PLAIN_MOST:
			until *= sqrt(float(plain_most(triangles, copies)) / PLAIN_MOST)
		if n > 0:
			until = minf(until, float(draws[n - 1]["until"]) * APART)
		if until != float(row["until"]):
			row = row.duplicate()
			row["until"] = until
		draws.append(row)
	out["draws"] = draws
	return out


## Tiers [param tiers] with the drawings alone that are any different for a prop drawn as [param ways] (`{way: its meshes}`): one
## with nothing round is no finer `close`, and one of a few faces has no fewer `half`.
static func told_apart(tiers: Dictionary, ways: Dictionary) -> Dictionary:
	var whole := weight_of(ways["whole"])
	var draws := (tiers["draws"] as Array).filter(func(row: Dictionary) -> bool:
		match String(row["draw"]):
			"close":
				return weight_of(ways["close"]) > whole * FINER
			"half":
				return weight_of(ways["half"]) < whole * FEWER
		return true)
	# (the last of its worked drawings goes on as far as the last of them all would)
	var out := tiers.duplicate()
	out["draws"] = draws
	var last := func(rows: Array) -> int:
		return rows.rfind_custom(func(row: Dictionary) -> bool: return not String(row["draw"]) in ["plain", "shape"])
	var was: int = last.call(tiers["draws"])
	var now: int = last.call(draws)
	if now >= 0 and draws[now] != tiers["draws"][was]:
		draws[now] = (draws[now] as Dictionary).duplicate()
		draws[now]["until"] = tiers["draws"][was]["until"]
	return out


## How many copies may be together in a drawing of [param triangles] before they are cut apart, where [param crowd] of one of
## [constant HEAVY] may: as many triangles as those have, for all of a square is worked while any of it is near. So a thing's own
## model is cut small and its far shape hardly at all.
static func crowd_of(crowd: int, triangles: int) -> int:
	return maxi(roundi(float(crowd) * HEAVY / maxf(float(triangles), 1.0)), mini(crowd, CROWD_LEAST))


## An outline's four corners at height [param y], round from the front left.
static func _ring(o: Vector4, y: float) -> PackedVector3Array:
	return PackedVector3Array([Vector3(o.x, y, o.w), Vector3(o.y, y, o.w), Vector3(o.y, y, o.z), Vector3(o.x, y, o.z)])


static func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, band: Array, v: PackedVector3Array, n: PackedVector3Array,
		colors: PackedColorArray, parts: PackedFloat32Array) -> void:
	for t: Array in [[a, c, b], [a, d, c]]:
		var p: Vector3 = t[0]
		var q: Vector3 = t[1]
		var r: Vector3 = t[2]
		# (the engine's front faces run clockwise)
		var up := (r - p).cross(q - p)
		if up.length() < 1e-12:
			continue
		up = up.normalized()
		for x: Vector3 in [p, q, r]:
			v.append(x)
			n.append(up)
			colors.append(band[0])
			parts.append(band[1])


## The color of faces [param v] between heights [param from] and [param to] and whose tint it takes: `[Color, float]` - the part
## most of them there are of, the average of its own, each by its size ([param up]: those facing up alone, where there are any).
static func _band(v: PackedVector3Array, colors: PackedColorArray, parts: PackedFloat32Array, from: float, to: float, up: bool) \
		-> Array:
	var here := {}       # a part -> its colors' sum (a Vector4) and their size, between the two heights
	var any := {}        # ...and at every height
	for t in v.size() / 3:
		var a := v[t * 3]
		var b := v[t * 3 + 1]
		var c := v[t * 3 + 2]
		var cross := (b - a).cross(c - a)
		var area := cross.length()
		var col := colors[t * 3].srgb_to_linear()
		var w := Vector4(col.r, col.g, col.b, colors[t * 3].a) * area
		_weigh(any, parts[t * 3], w, area)
		var lo := minf(a.y, minf(b.y, c.y))
		var hi := maxf(a.y, maxf(b.y, c.y))
		if hi < from or lo > to or (up and absf(cross.y) < area * 0.3):
			continue
		var within := clampf((minf(hi, to) - maxf(lo, from)) / maxf(hi - lo, 1e-6), 0.02, 1.0) if hi > lo else 1.0
		_weigh(here, parts[t * 3], w * within, area * within)
	var from_all := here if not here.is_empty() else any
	var most := 0.0
	for k: Variant in from_all:
		if not from_all.has(most) or float(from_all[k][1]) > float(from_all[most][1]):
			most = float(k)
	if from_all.is_empty():
		return [Color.WHITE, 0.0]
	var got: Vector4 = (from_all[most][0] as Vector4) / maxf(float(from_all[most][1]), 1e-12)
	var out := Color(got.x, got.y, got.z).linear_to_srgb()
	out.a = clampf(got.w, -1.0, 1.0)
	return [out, most]


static func _weigh(into: Dictionary, part: float, color: Vector4, area: float) -> void:
	var was: Array = into.get(part, [Vector4.ZERO, 0.0])
	into[part] = [(was[0] as Vector4) + color, float(was[1]) + area]


## The copies [param copies] cut by the square of tiles each is drawn with ([param chunks], [method Tiles.chunk]): a `Vector3i`
## for each square -> its copies.
##
## Cut instead in blocks [param blocks] (m; 0 not) across, up and along, where the ground itself rises and turns over ([Ribbon]).
static func squares(copies: InstancedProps.Copies, chunks: Array, blocks := 0.0) -> Dictionary:
	var out := {}
	for i in copies.count():
		var o := copies.xforms[i].origin
		var at := Tiles.chunk(Vector2(o.x, o.z) * 100.0, chunks) if blocks <= 0.0 else Vector3i((o / blocks).floor())
		var c: InstancedProps.Copies = out.get(at)
		if c == null:
			c = InstancedProps.Copies.new()
			out[at] = c
		c.take(copies, i)
	return out


## [param copies] into [param out], cut in four about the middle of what they fill while more than [param most] of them are
## together (0: never) and [param worth] (asked with the box they fill and how large the largest is) says one is ever seen near.
static func _parted(copies: InstancedProps.Copies, box: AABB, most: int, worth: Callable,
	out: Array[InstancedProps.Copies]) -> void:
	if most <= 0 or copies.count() <= most:
		out.append(copies)
		return
	var fill := filled(copies, box)
	var all: AABB = fill[0]
	if maxf(all.size.x, all.size.z) < float(fill[1]) * 4.0 or not worth.call(all, fill[1]):
		out.append(copies)
		return
	var mid := all.get_center()
	var four: Array[InstancedProps.Copies] = []
	for _k in 4:
		four.append(InstancedProps.Copies.new())
	for i in copies.count():
		var o := copies.xforms[i].origin
		four[(1 if o.x > mid.x else 0) + (2 if o.z > mid.z else 0)].take(copies, i)
	for c in four:
		if c.count() == copies.count():
			out.append(copies)
			return
		if c.count() > 0:
			_parted(c, box, most, worth, out)


## The box [param copies] of a prop whose own box is [param box] fill (m), and the longest side of the largest of them: `[AABB,
## float]`.
static func filled(copies: InstancedProps.Copies, box: AABB) -> Array:
	var out := AABB()
	var most := 0.0
	for i in copies.count():
		var b := copies.xforms[i] * box
		out = b if i == 0 else out.merge(b)
		var basis := copies.xforms[i].basis
		most = maxf(most, maxf(basis.x.length() * box.size.x, maxf(basis.y.length() * box.size.y, basis.z.length() * box.size.z)))
	return [out, most]


## The MultiMesh buffer of far copies [param copies] colored apart in [param asked]: as [method InstancedProps.buffer] gives it,
## the tint of each of those parts between a copy's transform and its own numbers.
static func buffer(copies: InstancedProps.Copies, asked: Array) -> PackedFloat32Array:
	var plain := InstancedProps.buffer(copies)
	if asked.is_empty():
		return plain
	var out := PackedFloat32Array()
	for i in copies.count():
		var o := i * InstancedProps.STRIDE
		out.append_array(plain.slice(o, o + 12))
		for k in PARTS_MOST:
			out.append(float(InstancedProps.packed(copies.tints(String(asked[k]))[i])) if k < asked.size() else 0.0)
		out.append_array(plain.slice(o + 12, o + InstancedProps.STRIDE))
	return out


# How much larger than it was made a copy at [param xf] is, by its longest side.
static func _large(xf: Transform3D) -> float:
	return maxf(xf.basis.x.length(), maxf(xf.basis.y.length(), xf.basis.z.length()))


# The materials each of [param tiers]' draws is shown with, told where it begins and ends (shaders/handed_over.gdshaderinc):
# `{mats (one for each of its [param ways]), shade (its shadow's alone, null for none)}` each. [param its]: how long the thing is,
# the least size a copy counts as, the band, and how far off its row is drawn (0: however far).
static func _handings(ways: Dictionary, tiers: Dictionary, its: Vector4) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rows: Array = tiers["draws"]
	var lens := float(tiers["lens"])
	var from := 0.0
	for n in rows.size():
		var row: Dictionary = rows[n]
		var to := minf(WorldTiers.distance(1.0, float(row["until"]), lens), 1e9)
		var tell := func(w: Dictionary) -> ShaderMaterial:
			var mat := PropBuilds.material_copy(w["material"] as ShaderMaterial) as ShaderMaterial
			mat.set_shader_parameter("handed", Vector4(from, to, its.z, its.y))
			mat.set_shader_parameter("handed_spans", Vector2(its.x, its.w))
			mat.set_shader_parameter("handed_in", Projection((w["xform"] as Transform3D).affine_inverse()))
			return mat
		var mats: Array[ShaderMaterial] = []
		for w: Dictionary in ways[String(row["draw"])]:
			mats.append(tell.call(w))
		var casts := String(row["casts"])
		out.append({"mats": mats, "shade": tell.call((ways[casts] as Array)[0]) \
			if bool(row["shadows"]) and not casts.is_empty() else null})
		from = to
	return out


## Built prop [param built] (its faces [param faces], [method faces_of]) drawn at every copy of [param copies] as [param tiers]
## ([method WorldTiers.of]) say: a node holding, for each square of tiles and each way it is drawn there, its MultiMeshes. [param
## shadows] whether its row casts them, [param far] (m; 0 none) past which its row is not drawn. Each way has one material over
## every square, the node's `mats` metadata.
static func drawn(built: Dictionary, faces: Dictionary, copies: InstancedProps.Copies, tiers: Dictionary, shadows := true,
		far := 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Tiered"
	if copies.count() == 0:
		return holder
	var weighs := (faces["verts"] as PackedVector3Array).size() / 3
	var span: Vector3 = (built["size"] as AABB).size
	var longest := maxf(span.x, maxf(span.y, span.z))
	var ways := near_ways(merged(InstancedProps.meshes_of(built)), longest, _ever_close(copies, tiers, longest))
	tiers = told_apart(tiers, ways)
	var worked := (tiers["draws"] as Array).map(func(row: Dictionary) -> String: return row["draw"]).filter(
		func(way: String) -> bool: return ways.has(way))
	tiers = for_weight(tiers, weighs, copies.count(), weight_of(ways[worked[-1]]) if not worked.is_empty() else 0)
	# (each part's one, whichever way it is drawn)
	var its := Vector2(longest, span.y)
	var rich := float(tiers.get("rich", 0.0))
	var mats_of: Array[ShaderMaterial] = []
	for way: String in ways:
		var of: Array = ways[way]
		var told: Array = []
		for i in of.size():
			var m: Dictionary = of[i]
			if i >= mats_of.size():
				var mat := PropBuilds.material_copy(m["material"] as ShaderMaterial) as ShaderMaterial
				mats_of.append(mat)
				mat.set_shader_parameter("instanced", true)
				mat.set_shader_parameter("window", InstancedProps.is_window(m["name"]))
				InstancedProps.hang(mat, m)
				mat.set_shader_parameter("wing", Wanders.is_wing(m["name"]))
				mat.set_shader_parameter("rich", rich)
				mat.set_shader_parameter("rich_span", its)
				mat.set_shader_parameter("rich_in", Projection(m["xform"] as Transform3D))
			told.append({"mesh": m["mesh"], "material": mats_of[i], "xform": m["xform"],
				"part": ColorSets.part_for(m["name"], copies.parts)})
		ways[way] = told
	var struck := struck_of(merged(InstancedProps.meshes_of(built)))
	ways["plain"] = []
	ways["shape"] = []
	for k: String in ["plain", "shape"]:
		var mat := ShaderMaterial.new()
		mat.shader = FAR_SHADER
		mat.set_shader_parameter("rich", rich)
		mat.set_shader_parameter("rich_span", its)
		for told: String in struck:
			mat.set_shader_parameter(told, struck[told])
		(ways[k] as Array).append({"mesh": plain_of(faces, weighs, copies.count()) if k == "plain" else shape_of(faces),
			"material": mat,
			"xform": Transform3D.IDENTITY})
	var asked := copies.parts.keys().slice(0, PARTS_MOST)
	var blocks := float(tiers.get("blocks", 0.0))
	var cut := squares(copies, tiers["chunks"], blocks)
	var lens := float(tiers["lens"])
	var band := float(tiers["band"])
	var least := 0.0
	for xf in copies.xforms:
		least = maxf(least, _large(xf) * longest * 0.5)
	var told_of := _handings(ways, tiers, Vector4(longest, least, band, far))
	var mats: Array[ShaderMaterial] = []
	for row: Dictionary in told_of:
		mats.append_array(row["mats"])
		if row["shade"] != null:
			mats.append(row["shade"])
	holder.set_meta("mats", mats)
	holder.set_meta(HANDS, true)
	var steps := int(tiers.get("steps", 0))
	if steps > 0:
		holder.set_meta(STEPS, steps)
		for mat in mats:
			mat.set_shader_parameter("handed_steps", steps)
	# (cut in blocks, a camera goes anywhere among them)
	if blocks > 0.0:
		tiers = tiers.duplicate()
		tiers["roam"] = 1e6
	# (a square that is never seen as more than its last drawing is not worth cutting)
	var last := (tiers["draws"] as Array).size() - 1
	var near_by := float((tiers["draws"][maxi(last - 1, 0)] as Dictionary)["until"])
	var worth := func(b: AABB, size: float) -> bool:
		var c := b.get_center()
		return WorldTiers.nearest(tiers, Vector2(c.x, c.z)) - b.size.length() * 0.5 \
			< WorldTiers.distance(size, near_by, lens)
	# (cut by what each drawing weighs, the same for all that are cut as small)
	var by_crowd := {}
	var cut_for := func(weight: int) -> Array[Square]:
		var crowd := crowd_of(int(tiers["crowd"]), weight)
		if not by_crowd.has(crowd):
			var parted: Array[InstancedProps.Copies] = []
			for at: Vector3i in cut:
				_parted(cut[at], built["size"], crowd, worth, parted)
			var some: Array[Square] = []
			for here in parted:
				some.append(Square.new(here, built["size"], longest, least, tiers))
			by_crowd[crowd] = some
		return by_crowd[crowd]
	var untils := PackedFloat32Array()
	for n: int in (tiers["draws"] as Array).size():
		var row: Dictionary = tiers["draws"][n]
		untils.append(float(row["until"]))
		var each: Array = ways[String(row["draw"])]
		var casts := String(row["casts"]) if shadows and bool(row["shadows"]) else ""
		for sq: Square in cut_for.call(weight_of(each)):
			var ends := sq.ends(untils, lens, band, far)
			if ends.y <= sq.nearest or ends.y <= ends.x:
				continue
			for j in each.size():
				var w: Dictionary = each[j]
				var told: PackedFloat32Array = sq.near(w["xform"], w["part"]) if w.has("part") else sq.far(asked)
				var mmi := _node(sq, w["mesh"], told, not w.has("part") and not asked.is_empty(), ends)
				mmi.material_override = (told_of[n]["mats"] as Array)[j]
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and bool(row["shadows"]) \
					and casts.is_empty() else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.set_meta("way", String(row["draw"]))
				mmi.set_meta(DRAWING, n)
				holder.add_child(mmi)
		if casts.is_empty():
			continue
		var by: Dictionary = (ways[casts] as Array)[0]
		for sq: Square in cut_for.call(weight_of(ways[casts])):
			var ends := sq.ends(untils, lens, band, far)
			if ends.y <= sq.nearest or ends.y <= ends.x:
				continue
			var shade := _node(sq, by["mesh"], sq.far(asked), not asked.is_empty(), ends)
			shade.material_override = told_of[n]["shade"]
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			shade.set_meta("casts", true)
			shade.set_meta(DRAWING, n)
			holder.add_child(shade)
	holder.set_meta(EASES, WorldTiers.eases(tiers, weighs * copies.count()))
	return holder


# Whether any of [param copies] of a thing [param longest] m long is ever seen large enough for the first of [param tiers]' draws.
static func _ever_close(copies: InstancedProps.Copies, tiers: Dictionary, longest: float) -> bool:
	var until := float((tiers["draws"][0] as Dictionary)["until"])
	for xf in copies.xforms:
		if WorldTiers.nearest(tiers, Vector2(xf.origin.x, xf.origin.z)) \
				< WorldTiers.distance(_large(xf) * longest, until, float(tiers["lens"])):
			return true
	return false


# The copies of square [param sq] drawn with mesh [param mesh], their numbers [param told] ([param tinted]: with colors), seen
# from [param ends]'s x off to its y (m; INF for ever).
static func _node(sq: Square, mesh: Mesh, told: PackedFloat32Array, tinted: bool, ends: Vector2) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = tinted
	mm.mesh = mesh
	mm.instance_count = sq.copies.count()
	mm.buffer = told
	MadeOf.tell(mm, told)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.custom_aabb = sq.box
	mmi.visibility_range_begin = ends.x
	mmi.visibility_range_end = ends.y if ends.y < INF else 0.0
	mmi.set_meta(InstancedProps.WHICH, sq.copies.which)
	return mmi


## How many triangles the meshes of drawing [param each] are together.
static func weight_of(each: Array) -> int:
	var n := 0
	for w: Dictionary in each:
		var mesh := w["mesh"] as ArrayMesh
		for s in mesh.get_surface_count() if mesh != null else 0:
			var i := mesh.surface_get_array_index_len(s)
			n += (i if i > 0 else mesh.surface_get_array_len(s)) / 3
	return n


## Copies drawn together: the box they fill, how large the largest and the smallest of them are, and the nearest a camera comes.
class Square:
	var copies: InstancedProps.Copies
	var box: AABB
	var half := 0.0
	var big := 0.0
	var small := INF
	var nearest := 0.0
	# (worked once for all that draw the same copies the same way)
	var _far := PackedFloat32Array()
	var _near := {}

	func _init(of: InstancedProps.Copies, thing: AABB, longest: float, least: float, tiers: Dictionary) -> void:
		copies = of
		box = TieredProps.filled(of, thing)[0]
		half = box.size.length() * 0.5
		for xf in of.xforms:
			var its := maxf(TieredProps._large(xf) * longest, least)
			big = maxf(big, its)
			small = minf(small, its)
		var mid := box.get_center()
		nearest = WorldTiers.nearest(tiers, Vector2(mid.x, mid.z))

	## From how far off to how far off it may hold a copy of the last of the drawings that end at the sizes [param untils].
	func ends(untils: PackedFloat32Array, lens: float, band: float, far_off: float) -> Vector2:
		var n := untils.size() - 1
		var to := WorldTiers.distance(big, untils[n], lens) + half
		if far_off > 0.0:
			to = minf(to, far_off + half)
		return Vector2(0.0 if n == 0 else maxf(WorldTiers.distance(small, untils[n - 1], lens) * (1.0 - band) - half, 0.0), to)

	func near(xform: Transform3D, part: Variant) -> PackedFloat32Array:
		var key := [xform, part]
		if not _near.has(key):
			_near[key] = InstancedProps.buffer(copies, xform, part)
		return _near[key]

	func far(asked: Array) -> PackedFloat32Array:
		if _far.is_empty():
			_far = TieredProps.buffer(copies, asked)
		return _far
