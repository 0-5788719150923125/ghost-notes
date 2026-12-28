extends RefCounted
class_name RoadStrips

## RoadStrips - whole roads, modeled along the streets and courses of a world ([constant SCHEMA], a `distributions.json`'s
## `roads`): a paved carriageway with its lanes marked, a strip to park in along each side, a kerb and a pavement, laid on the
## land as it lies.
##
## A road is as wide as its street was cut (kerb to kerb) and has as many lanes as fit in it ([method lanes_in]), which is what
## drives down it goes by too ([Movers] `lane`). A street narrower than `least` stays the worn lane it was.
##
## WHERE WAYS MEET there is a square of the same paving ([Squares]), every kerb ending at its edge.
##
## WHERE TWO ROADS MEET their ground is one: each one's kerbs, pavements and markings end where the other's carriageway begins,
## and their paving is laid by where it is in the world, so one lies on the other unseen. A road breaks off where the land is
## under water, where a bridge carries it and where it goes under a hill ([Grades]): a portal stands at each end of that.
##
## What stands by one opens on it ([Kerbside]), and a door set back from it has a paved way to it.
##
## It is level across, as high as the land is anywhere under it ([method Grades.bench]), its sides going down to the land.
##
## Use: [method built] on a worker. Test: tests/world/road_strips_unit.gd.

const SHADER := preload("res://shaders/road.gdshader")
const SCHEMA := {"type": "record", "blurb": "Whole roads modeled along the streets: paving, lanes, parking, kerbs and pavements.",
	"fields": {
	"of": {"type": "list", "of": {"type": "key"}, "required": true,
		"blurb": "What they run along: courses with a `road`, and distributions that cut streets that wind."},
	"least": {"type": "centimeters", "min": 0.5, "max": 100.0, "default": 3.5,
		"blurb": "How wide a street is at the least to be a road (m): a narrower one stays a lane."},
	"lane": {"type": "centimeters", "min": 0.2, "max": 20.0, "default": 1.2,
		"blurb": "How wide one lane is (m): a car and a half."},
	"park": {"type": "centimeters", "max": 20.0, "default": 1.1,
		"blurb": "How wide the strip is along each side that cars stand in (m; 0 none)."},
	"pavement": {"type": "centimeters", "max": 20.0, "default": 0.7,
		"blurb": "How wide the pavement is past each kerb (m; 0 none)."},
	"kerb": {"type": "centimeters", "max": 2.0, "default": 0.12, "blurb": "How high the pavement stands over the road (m)."},
	"stone": {"type": "centimeters", "max": 5.0, "default": 0.32,
		"blurb": "How long one paving stone is (m; 0: smooth, as tarmac is)."},
	"rough": {"type": "fraction", "default": 0.0,
		"blurb": "How rough they are: 0 laid in courses and kept, 0.5 worn to rock and rubble with ruts in it, 1 hardly more than broken rock, its lines long gone."},
	"reach": {"type": "centimeters", "min": 10.0, "max": 6000.0, "default": 1200.0,
		"blurb": "How far out from the middle they are modeled (m)."},
	"color": {"type": "color", "default": "#6d675f", "blurb": "The paving's color."},
	"edge_color": {"type": "color", "default": "#a39b8c", "blurb": "The kerb's and the pavement's."},
	"mark_color": {"type": "color", "default": "#d9d2c0", "blurb": "The color of the lines between its lanes."},
	"marks": {"type": "fraction", "default": 0.7, "blurb": "How plainly the lines show: 1 fresh paint, 0.3 worn away, 0 none."}}}
## How high a road lies over the land (cm): over what its own triangles cut off; and how far apart it is measured along.
const OVER := 0.2
const PIECE := 3.0
## How far a road goes on into a portal (cm): past its dark, so it is never seen to end.
const MOUTH := 4.5
const CELL := 12.0


## A road: where it runs, how wide it is (cm).
class Road:
	extends RefCounted
	var line := PackedVector2Array()
	var wide := 0.0


## How many lanes each way a road [param wide] cm wide has with lanes of [param lane] and strips to park in of [param park].
static func lanes_in(wide: float, lane: float, park: float) -> int:
	return maxi(1, floori((wide * 0.5 - park) / maxf(lane, 0.01) + 0.05))


## The roads [param spec] asks for: along [param courses] first, then along the streets [param placed] cut that are none of those.
static func roads_of(spec: Dictionary, placed: Array[Distribution.Placed], courses: Array[Courses.Line]) -> Array[Road]:
	var out: Array[Road] = []
	var of: Array = spec["of"]
	var least := float(spec["least"])
	var reach := float(spec["reach"])
	var near := Layouts.Buckets.new(CELL)
	for c in courses:
		if not of.has(c.key) or float(c.spec.get("road", 0.0)) < least:
			continue
		for way in c.within(-1.0, reach, PIECE):
			var r := Road.new()
			r.line = way
			r.wide = float(c.spec["road"])
			out.append(r)
			for p in way:
				near.put(p, out.size() - 1)
	var bounds := Rect2(-reach, -reach, reach * 2.0, reach * 2.0)
	for p in placed:
		if not of.has(p.key) or not p.winding:
			continue
		var at := 0
		for way in Layouts.chains(p.streets):
			var wide := p.street_wide[at] if at < p.street_wide.size() else p.street_width
			at += way.size() - 1
			if wide < least or not bounds.has_point(way[way.size() / 2]):
				continue
			# (a street laid along a course is that course's road)
			var on := 0
			for k: int in [way.size() / 4, way.size() / 2, way.size() * 3 / 4]:
				on += 1 if near.nearest(way[k], PIECE) < PIECE else 0
			if on >= 2:
				continue
			var r := Road.new()
			r.line = way
			r.wide = wide
			out.append(r)
	return out


## The streets of the grids rows [param rows] cut and the high streets [param paved] paves of the cities they grow, laid into
## [param land] by [param grades]: what each of those rows grew, by its key, for it to be stood as it was before the land was cut
## ([member Distribution.Before.grown]).
static func graded(paved: Variant, rows: Array, land: Landform, seed: int, courses: Array[Courses.Line],
	grades: Grades) -> Dictionary:
	var out := {}
	if land == null:
		return out
	_grids(rows, land, seed, courses, grades)
	if not paved is Dictionary or land.strip:
		return out
	var spec: Dictionary = Schema.filled(paved, SCHEMA)
	var placed: Array[Distribution.Placed] = []
	for row: Dictionary in rows:
		if not (spec["of"] as Array).has(row["key"]) or not row["layout"] is Dictionary \
				or String((row["layout"] as Dictionary).get("use", "")) != "grown":
			continue
		var pts := Distribution.grown_of(row, seed, courses, land)
		out[row["key"]] = pts
		placed.append(streets_of(row["key"], pts))
	if not placed.is_empty():
		for r: Road in roads_of(spec, placed, courses).slice(roads_of(spec, [], courses).size()):
			grades.street(land, r.line, r.wide)
	return out


## The streets row [param key] grew as [param pts], as [method roads_of] reads them.
static func streets_of(key: String, pts: Layouts.Points) -> Distribution.Placed:
	var p := Distribution.Placed.new()
	p.key = key
	p.streets = pts.streets
	p.street_wide = pts.street_wide
	p.winding = pts.winding
	return p


# The straight streets ([constant Layouts.STRAIGHT]) of every place that stands in the middle alone, where the land's paint shows
# them.
static func _grids(rows: Array, land: Landform, seed: int, courses: Array[Courses.Line], grades: Grades) -> void:
	if float((land.spec.get("paint", {}) as Dictionary).get("streets", 0.0)) <= 0.0:
		return
	for row: Dictionary in rows:
		var lay: Dictionary = row["layout"] if row["layout"] is Dictionary else {}
		if not Layouts.STRAIGHT.has(String(lay.get("use", ""))) or not (row.get("tiles", []) as Array).is_empty():
			continue
		var pts := Distribution.grown_of(row, seed, courses, land)
		var at := 0
		for way in Layouts.chains(pts.streets):
			var wide := pts.street_wide[at] if at < pts.street_wide.size() else float(lay.get("street", 1.8))
			at += way.size() - 1
			grades.street(land, way, wide)


## The roads of [param spec] on [param land], a node of a mesh a road, all in one material. A worker's.
## Roads run under the land along [param bores].
static func built(spec: Dictionary, placed: Array[Distribution.Placed], courses: Array[Courses.Line], land: Landform,
		bores: Array[PackedVector3Array] = []) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Roads"
	var roads := roads_of(spec, placed, courses)
	var near := Layouts.Buckets.new(CELL)
	for i in roads.size():
		for p in roads[i].line:
			near.put(p, i)
	var carried := Grades.Carried.new(Distribution.spans_of(placed), bores)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	for k: String in ["color", "edge_color", "mark_color"]:
		mat.set_shader_parameter(k, Color.html(String(spec[k])))
	for k: String in ["lane", "park", "stone", "marks", "rough"]:
		mat.set_shader_parameter(k, float(spec[k]))
	# (a square is another road's ground to every road that comes into it)
	var lines: Array[PackedVector2Array] = []
	var wides := PackedFloat32Array()
	for r in roads:
		lines.append(r.line)
		wides.append(r.wide)
	var larger := 0.0
	for p in placed:
		larger = maxf(larger, p.squares if not p.streets.is_empty() else 0.0)
	var places: Array[Squares.Place] = []
	var open := Layouts.Buckets.new(CELL * 2.0)
	for q in Squares.of(Squares.Net.new(lines, wides), larger if larger > 0.0 or not placed.any(func(p: Distribution.Placed) -> bool:
			return not p.streets.is_empty()) else 0.0):
		if land != null and land.wet_at(q.at.x, q.at.y) > -0.4:
			continue
		open.put(q.at, places.size())
		places.append(q)
	if not places.is_empty():
		var ground := MeshInstance3D.new()
		ground.name = "Squares"
		ground.mesh = _squares(places, land)
		ground.material_override = mat
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(ground)
	for i in roads.size():
		var mesh := _strip(roads[i], i, roads, near, spec, land, carried, places, open)
		if mesh == null:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Road %d" % (i + 1)
		mi.mesh = mesh
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	var ways := _doorways(placed, land)
	if ways != null:
		var mi := MeshInstance3D.new()
		mi.name = "Doorways"
		mi.mesh = ways
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(mi)
	return holder


## The ways from the pavement to the doors set back from it ([member Distribution.Placed.doorways]), paved as it is: a slab each,
## its sides going down to the land. Null for none.
static func _doorways(placed: Array[Distribution.Placed], land: Landform) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	for p in placed:
		for k in p.doorways.size() / 2:
			var from := p.doorways[k * 2]
			var to := p.doorways[k * 2 + 1]
			var way := Vector2(to.x - from.x, to.z - from.z)
			var across := way.orthogonal().normalized() * p.doorway_wide[k] * 0.5
			var side := Vector3(across.x, 0.0, across.y)
			var top: Array[Vector3] = [from - side, to - side, to + side, from + side]
			var told: Array[Vector2] = [Vector2(-across.length(), 0.0), Vector2(-across.length(), way.length()),
				Vector2(across.length(), way.length()), Vector2(across.length(), 0.0)]
			var low: Array[Vector3] = []
			for q in top:
				low.append(Vector3(q.x, minf(q.y, land.height_at(q.x, q.z) if land != null else q.y) - 0.3, q.z))
			var faces: Array = [[top[0], top[1], top[2], top[3]]]
			var tells: Array = [told]
			for e in 4:
				var on := (e + 1) % 4
				faces.append([top[e], top[on], low[on], low[e]])
				tells.append([told[e], told[on], told[on], told[e]])
			for f in faces.size():
				for j: int in [0, 1, 2, 0, 2, 3]:
					v.append((faces[f][j] as Vector3) * 0.01)
					uv.append(tells[f][j])
					uv2.append(Vector2(1000.0, 0.0))
					c.append(Color(1.0, 0.0, 0.0, 1.0))
	if v.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## How far [param p] is inside another road's carriageway than road [param own]'s (cm, below 0 outside all of them).
static func _inside(p: Vector2, own: int, roads: Array[Road], near: Layouts.Buckets, places: Array[Squares.Place],
		open: Layouts.Buckets) -> float:
	var out := -INF
	for r in 2:
		for square: Array in open.ring(p, r):
			for e: Array in square:
				var q := places[int(e[1])]
				out = maxf(out, Squares.edge(q, p - q.at) - p.distance_to(q.at))
	for r in 2:
		for square: Array in near.ring(p, r):
			for e: Array in square:
				var i := int(e[1])
				if i != own:
					# (its points stand PIECE apart: the nearest is off by no more than half of that)
					var d := (e[0] as Vector2).distance_squared_to(p)
					out = maxf(out, roads[i].wide * 0.5 - sqrt(maxf(d - PIECE * PIECE * 0.2, 0.0)))
	return out


static func _strip(road: Road, own: int, roads: Array[Road], near: Layouts.Buckets, spec: Dictionary,
	land: Landform, carried: Grades.Carried, places: Array[Squares.Place], open: Layouts.Buckets) -> ArrayMesh:
	var half := road.wide * 0.5
	var pave := float(spec["pavement"])
	var kerb := float(spec["kerb"])
	# across it: how far from its middle, how high, and what it is (0 the road, 1 the kerb and the pavement)
	var cols: Array[Vector3] = []
	var inner := maxi(2, ceili(road.wide / 2.5))
	if pave > 0.0:
		cols.append_array([Vector3(-half - pave, -0.5, 1.0), Vector3(-half - pave, kerb, 1.0), Vector3(-half, kerb, 1.0),
			Vector3(-half, 0.0, 1.0)])
	for k in inner + 1:
		cols.append(Vector3(lerpf(-half, half, float(k) / float(inner)), 0.0, 0.0))
	if pave > 0.0:
		cols.append_array([Vector3(half, 0.0, 1.0), Vector3(half, kerb, 1.0), Vector3(half + pave, kerb, 1.0),
			Vector3(half + pave, -0.5, 1.0)])
	else:
		cols.push_front(Vector3(-half, -0.5, 0.0))
		cols.append(Vector3(half, -0.5, 0.0))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	var gone := 0.0
	var before := false
	var line := road.line
	for i in line.size():
		if i > 0:
			gone += line[i].distance_to(line[i - 1])
		if land != null and land.wet_at(line[i].x, line[i].y) > -0.4:
			before = false
			continue
		var dir := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var borne := carried.level(line[i], dir)
		var mouth := not is_nan(borne) and carried.mouth(line[i], MOUTH)
		if not is_nan(borne) and not mouth:
			before = false
			continue
		var across := Vector2(-dir.y, dir.x)
		var level := Grades.bench(land, line[i], half + pave) if land != null else 0.0
		if mouth:
			level = borne - OVER
		var from := v.size()
		for q in cols:
			var p := line[i] + across * q.x
			var into := _inside(p, own, roads, near, places, open)
			var met := smoothstep(-0.6, 0.3, into)
			# (its kerb and pavement go down under the road that crosses them)
			var up := q.y if q.z < 0.5 else lerpf(q.y, -0.45, met)
			var y := level + OVER + up
			if q.y < 0.0 and land != null:
				y = minf(y, land.height_at(p.x, p.y) - 0.3)
			v.append(Vector3(p.x, y, p.y) * 0.01)
			uv.append(Vector2(q.x, gone))
			uv2.append(Vector2(half, q.y))
			c.append(Color(q.z, met, 0.0, 1.0))
		if before:
			var w := cols.size()
			for k in w - 1:
				var a := from - w + k
				for j: int in [a, a + 1, from + k, from + k, a + 1, from + k + 1]:
					idx.append(j)
		before = true
	if idx.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The portals of bores [param bores] under roads [param wide] cm wide ([member Grades.bore_wide]), one at each end that is in the
## world's reach: a wall of stone round a dark arch. A worker's.
static func portals(bores: Array[PackedVector3Array], wide: PackedFloat32Array, seed: int) -> Node3D:
	var copies := InstancedProps.Copies.new()
	for i in bores.size():
		var line := bores[i]
		for e in 2:
			var at := line[0] if e == 0 else line[line.size() - 1]
			var to := line[1] if e == 0 else line[line.size() - 2]
			if maxf(absf(at.x), absf(at.z)) > Grades.REACH - Grades.PACE * 2.0:
				continue
			var out := Vector3(at.x - to.x, 0.0, at.z - to.z).normalized()
			var k := (wide[i] + 0.8) / PORTAL_WIDE
			copies.add(Transform3D(Basis(Vector3.UP.cross(out), Vector3.UP, out) * Basis.from_scale(Vector3.ONE * k),
				at * 0.01))
	if copies.count() == 0:
		return null
	var safe := Props.sanitize({"things": [portal()], "materials": {"stone": {"kind": "stone", "color": "#8d877c",
		"color2": "#55504a", "texture": "ashlar", "texture_size": 0.9, "bumps": 0.5, "weather": 0.4, "polish": 0.05},
		"dark": {"kind": "painted", "color": "#040404", "polish": 0.0}}}, ["#ffffff"])
	var node := InstancedProps.drawn(Props.build((safe["things"] as Array)[0], safe["materials"], seed, false, true), copies,
		true, 0.0)
	node.name = "Portals"
	return node


## The ground of squares [param places], lying on [param land] as the roads do: their paving, with no lines on it.
static func _squares(places: Array[Squares.Place], land: Landform) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var far := PackedVector2Array()        # (no edge of it is a kerb's)
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for q in places:
		var from := v.size()
		var rings := maxi(2, ceili(q.size / 2.0))
		for k in rings + 2:
			for a in ROUND:
				var dir := Vector2.RIGHT.rotated(TAU * float(a) / float(ROUND))
				var p := q.at + dir * Squares.edge(q, dir) * minf(float(k) / float(rings), 1.0)
				var y := Grades.bench(land, p, 1.5) + OVER + 0.01 if land != null else OVER + 0.01
				if k > rings:
					y -= 0.8
				v.append(Vector3(p.x, y, p.y) * 0.01)
				uv.append(Vector2(0.0, 0.0))
				far.append(Vector2(1000.0, 0.0))
				c.append(Color(0.0, 1.0, 0.0, 1.0))
		for k in rings + 1:
			for a in ROUND:
				var here := from + k * ROUND + a
				var on := from + k * ROUND + (a + 1) % ROUND
				for j: int in [here, on, here + ROUND, on, on + ROUND, here + ROUND]:
					idx.append(j)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = far
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## How many sides a square's outline is drawn with.
const ROUND := 28
## How wide the way through [method portal] is as built (cm).
const PORTAL_WIDE := 6.0

## A portal as a prop, facing +z, its threshold at the middle of its base.
static func portal() -> Dictionary:
	var half := PORTAL_WIDE * 0.5
	var face: Array = [[-half - 2.2, 0.0], [-half, 0.0], [-half, -2.2]]
	for k in range(1, 12):
		var a := PI * float(k) / 12.0
		face.append([-cos(a) * half, -2.2 - sin(a) * 2.4])
	face.append_array([[half, -2.2], [half, 0.0], [half + 2.2, 0.0], [half + 2.2, -6.2], [-half - 2.2, -6.2]])
	return {"name": "portal", "parts": [
		{"name": "wall", "shape": "extrude", "points": face, "height": 1.6, "bevel": 0.0, "at": [0.0, 0.0, -1.6],
			"turn": [90.0, 0.0, 0.0], "material": "stone"},
		{"name": "coping", "shape": "box", "size": [PORTAL_WIDE + 5.2, 0.6, 2.2], "round": 0.0, "at": [0.0, 6.2, -0.8],
			"material": "stone"},
		{"name": "mouth", "shape": "box", "size": [PORTAL_WIDE + 0.4, 5.0, 0.2], "round": 0.0, "at": [0.0, 0.0, -1.5],
			"material": "dark"}]}
