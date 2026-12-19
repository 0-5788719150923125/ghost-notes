extends RefCounted
class_name Approaches

## Approaches - a road's own surface from a bridge's end to where the road goes on: to a portal ([Grades]) or to where it is next
## seen. The bank between is too steep to wear a lane into, or lies lower than the deck: the surface goes straight from the one
## level to the other, never under the land, its sides going down to the ground, so a bank below it is filled.
##
## A stretch longer than [constant REACH], or one that comes to other water first, is none: the road does not go on there.
##
## Pure, for a worker. Test: tests/world/approaches_unit.gd.

## The longest stretch (cm), how far apart it is measured, how far a road has to be seen for it to go on, and the shortest.
const REACH := 30.0
const PACE := 1.0
const RUN := 4
const LEAST := 1.5
## How far it lies on into the deck and the road it comes to (cm), and how far its sides go down into the ground.
const ONTO := 0.6
const FOOT := 0.4
## The steepest ground a lane is seen worn into (its rise over its run), and the share of where the land turns to crag.
const WORN := 0.55
const CRAG := 0.8


## One: its line (cm, y its surface), how wide, whether it is a paved road's, and whether a portal is at its far end.
class Stretch:
	extends RefCounted
	var line := PackedVector3Array()
	var wide := 0.0
	var paved := false
	var portal := false


## Those of the bridges [param placed] stood, over [param land] with its roads under [param bores]; [param spec] is what its
## roads are paved as ({}: none are).
static func of(placed: Array[Distribution.Placed], courses: Array[Courses.Line], land: Landform,
		bores: Array[PackedVector3Array], spec: Dictionary, most: float) -> Array[Stretch]:
	var out: Array[Stretch] = []
	var own: Array[Distribution.Placed] = []
	var any := false
	for p in placed:
		any = any or not p.spans.is_empty()
		if not p.spans.is_empty() or not p.streets.is_empty():
			own.append(p)
	if land == null or not any:
		return out
	var paint: Dictionary = land.spec.get("paint", {})
	var drawn := WaysDrawn.of(own, courses, land, float(paint.get("path_width", 0.0)), float(paint.get("streets", 0.0)), bores,
		most)
	var painted := Squares.Net.new(drawn.ways, drawn.wide)
	var lines: Array[PackedVector2Array] = []
	var wides := PackedFloat32Array()
	if not spec.is_empty():
		for r in RoadStrips.roads_of(spec, own, courses):
			lines.append(r.line)
			wides.append(r.wide)
	var paved := Squares.Net.new(lines, wides)
	var ways: Array[PackedVector2Array] = []
	var all := PackedFloat32Array()
	for c in courses:
		if float(c.spec.get("road", 0.0)) > 0.0:
			for way in c.within(-1.0, most, WaysDrawn.PACE):
				ways.append(way)
				all.append(1.0)
	for p in own:
		for way in Layouts.chains(p.streets):
			ways.append(way)
			all.append(1.0)
	var net := Squares.Net.new(ways, all)
	var under := Grades.Carried.new(PackedVector3Array(), bores)
	var steep := minf(WORN, float(paint.get("steep", 1.0)) * CRAG)
	for p in own:
		for k in p.spans.size():
			var s := _from(p.spans[k], p.spans[k + 1 if k % 2 == 0 else k - 1], p.span_wide[k / 2], net, painted, paved, under,
				land, steep)
			if s != null:
				out.append(s)
	return out


static func _from(end: Vector3, other: Vector3, wide: float, net: Squares.Net, painted: Squares.Net, paved: Squares.Net,
		under: Grades.Carried, land: Landform, steep: float) -> Stretch:
	var at := Vector2(end.x, end.z)
	var dir := (at - Vector2(other.x, other.z)).normalized()
	var got := net.nearest(at, -1, 1.5)
	if got.is_empty():
		return null
	var pts := _on(net.ways[int(got[1])], at, dir)
	var portal := -1
	var seen := 0
	var last := -1
	for i in pts.size():
		var q := pts[i]
		if not is_nan(under.level(q, (q - pts[maxi(i - 1, 0)]).normalized() if i > 0 else dir)):
			portal = i
			last = i
			break
		if land.wet_at(q.x, q.y) > -Bridging.DRY:
			return null
		var on := not paved.nearest(q, -1, 0.0).is_empty() \
			or land.slope_at(q.x, q.y) < steep and not painted.nearest(q, -1, 0.0).is_empty()
		seen = seen + 1 if on else 0
		if seen >= RUN:
			last = i - RUN + 1
			break
	if last < 0 or portal < 0 and float(last) * PACE < LEAST:
		return null
	var out := Stretch.new()
	out.wide = wide
	out.portal = portal >= 0
	out.paved = not paved.nearest(pts[last], -1, 0.0).is_empty()
	var n := last
	var to := land.height_at(pts[n].x, pts[n].y) + Bridging.OVER
	if out.portal:
		to = under.level(pts[n], (pts[n] - pts[n - 1]).normalized() if n > 0 else dir)
		n = mini(n + ceili(RoadStrips.MOUTH / PACE), pts.size() - 1)
	var first := at - dir * ONTO
	out.line.append(Vector3(first.x, end.y - 0.04, first.y))
	for i in n + 1:
		var y := lerpf(end.y, to, minf(float(i) / maxf(float(last), 1.0), 1.0) if last > 0 else 1.0)
		if i > 0 and i <= last:
			# (by a portal the hill beside the road is no ground of the road's)
			y = maxf(y, (land.height_at(pts[i].x, pts[i].y) if out.portal else Grades.bench(land, pts[i], wide * 0.5))
				+ Bridging.OVER)
		out.line.append(Vector3(pts[i].x, y, pts[i].y))
	return out


# Line [param way] from where it is nearest [param at], the way [param dir] goes, its points [constant PACE] apart.
static func _on(way: PackedVector2Array, at: Vector2, dir: Vector2) -> PackedVector2Array:
	var k := 0
	var best := INF
	for i in way.size() - 1:
		var d := Geometry2D.get_closest_point_to_segment(at, way[i], way[i + 1]).distance_squared_to(at)
		if d < best:
			best = d
			k = i
	var step := 1 if (way[k + 1] - way[k]).dot(dir) > 0.0 else -1
	var i := k + 1 if step > 0 else k
	var out := PackedVector2Array([at])
	var here := at
	var gone := 0.0
	while gone < REACH and i >= 0 and i < way.size():
		if here.distance_to(way[i]) < PACE:
			i += step
			continue
		here = here.move_toward(way[i], PACE)
		gone += PACE
		out.append(here)
	return out


## The surfaces of [param stretches] on [param land], bent onto [param ribbon] where there is one: a lane's in [param earth], a
## paved road's as [param spec] says. Null with none.
static func built(stretches: Array[Stretch], land: Landform, ribbon: Ribbon, spec: Dictionary, earth: Color) -> Node3D:
	if stretches.is_empty():
		return null
	var holder := Node3D.new()
	holder.name = "Approaches"
	for paved: bool in [false, true]:
		var mesh := _mesh(stretches, paved, land)
		if mesh == null:
			continue
		var node := MeshInstance3D.new()
		node.name = "Paved" if paved else "Earth"
		node.mesh = ribbon.wrapped(mesh) if ribbon != null else mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = RoadStrips.SHADER
		for k: String in ["color", "edge_color", "mark_color"]:
			mat.set_shader_parameter(k, Color.html(String(spec[k])) if paved else earth)
		for k: String in ["lane", "park", "stone", "marks"]:
			mat.set_shader_parameter(k, float(spec[k]) if paved else (1.0 if k == "lane" else 0.0))
		node.material_override = mat
		holder.add_child(node)
	return holder


static func _mesh(stretches: Array[Stretch], paved: bool, land: Landform) -> ArrayMesh:
	var v := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for s in stretches:
		if s.paved != paved:
			continue
		var half := s.wide * 0.5
		var cols := PackedFloat32Array([-half, -half, -half * 0.5, 0.0, half * 0.5, half, half])
		var gone := 0.0
		for i in s.line.size():
			var p := s.line[i]
			var way := s.line[mini(i + 1, s.line.size() - 1)] - s.line[maxi(i - 1, 0)]
			var across := Vector2(-way.z, way.x).normalized()
			gone += p.distance_to(s.line[i - 1]) if i > 0 else 0.0
			var from := v.size()
			for k in cols.size():
				var q := Vector2(p.x, p.z) + across * cols[k]
				var y := p.y
				if k == 0 or k == cols.size() - 1:
					y = minf(y, land.height_at(q.x, q.y)) - FOOT
				v.append(Vector3(q.x, y, q.y) * 0.01)
				normals.append(Vector3.UP)
				uv.append(Vector2(cols[k], gone))
				uv2.append(Vector2(half if paved else 1000.0, 0.0))
				c.append(Color(0.0, 0.0, 0.0, 1.0))
			if i > 0:
				for k in cols.size() - 1:
					var a := from - cols.size() + k
					for j: int in [a, a + 1, from + k, from + k, a + 1, from + k + 1]:
						idx.append(j)
	if idx.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
