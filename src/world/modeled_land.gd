extends RefCounted
class_name ModeledLand

## ModeledLand - a land modeled from data, of the kind people build for wargames and model railways: its ground - hills, hollows, rivers
## cut into it and poured with resin water, roads, woods of flocked trees - and on it its places, each a thing ([Props]). What may be
## on it, its sizes and its colors are its [LandKind]'s; this is one land of that kind, built ([method build]) and then stood on
## ([method height_at]), seen past ([method blocks]) and drawn from above ([method plan_image]).
##
## A pure function of the land as written and the seed, with no tree and no globals: safe on a worker.
##
## Test: tests/world/modeled_land_unit.gd, and as a game's board tests/legacy/bespoke/game_land_check.gd.

var kind: LandKind
## The land, made safe ([method LandKind.sanitize]).
var spec := {}
var seed_value := 0
## The ground's heights over the flat board (centimeters), one a grid point, x fastest.
var heights := PackedFloat32Array()
var nx := 0
var nz := 0
## One cell of that grid (centimeters).
var cell := 1.0
## Each place built, by name: `{rig, node, size, at, turn, level}`.
var places := {}
## Every place's model as one mesh a sight line is tested against ([method blocks]), made by [method build]; null before it.
var _scenery: TriangleMesh = null


func _init(of_kind: LandKind, land: Dictionary, seed_of: int) -> void:
	kind = of_kind
	cell = kind.cell
	spec = kind.sanitize(land)
	seed_value = seed_of


# --- the ground

## The ground's height (centimeters over the flat board) at [param x], [param z] centimeters, before any place is made flat.
func _raw_height(x: float, z: float, noise: FastNoiseLite) -> float:
	var h := 0.0
	for hl: Dictionary in spec["hills"]:
		var d := Vector2(x, z).distance_to(Vector2(hl["at"][0], hl["at"][1]))
		var r := float(hl["radius"])
		if d < r:
			var k := 0.5 + 0.5 * cos(PI * d / r)
			var lump := 1.0 + float(hl["rough"]) * 0.35 * noise.get_noise_2d(x * 3.1, z * 3.1)
			h += float(hl["height"]) * k * k * (3.0 - 2.0 * k) * lump
	# ...a little unevenness, all of it above the flat board, so only a cut is ever water: none on a floor, which is laid flat
	if _inside():
		return h
	h += (noise.get_noise_2d(x * 0.9, z * 0.9) * 0.5 + 0.5) * 0.35
	for rv: Dictionary in spec["rivers"]:
		var d := _to_path(Vector2(x, z), rv["path"])
		var half := float(rv["width"]) * 0.5
		if d < half + 2.0:
			var cut := 1.0 - smoothstep(half * 0.55, half + 2.0, d)
			h = lerpf(h, -float(rv["depth"]), cut)
	for lk: Dictionary in spec["lakes"]:
		var d := Vector2(x, z).distance_to(Vector2(lk["at"][0], lk["at"][1]))
		var r := float(lk["radius"])
		if d < r + 2.0:
			h = lerpf(h, -1.2, 1.0 - smoothstep(r * 0.6, r + 2.0, d))
	return h


static func _to_path(p: Vector2, path: Array) -> float:
	var best := INF
	for i in path.size() - 1:
		var a := Vector2(path[i][0], path[i][1])
		var b := Vector2(path[i + 1][0], path[i + 1][1])
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))
	return best


## The ground's grid of heights, each place's ground made flat for it.
func _heights(breathe: Callable) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = hash([seed_value, "diorama"])
	noise.frequency = 0.05
	nx = int(kind.size.x / cell) + 1
	nz = int(kind.size.y / cell) + 1
	heights.resize(nx * nz)
	for j in nz:
		for i in nx:
			heights[j * nx + i] = _raw_height(float(i) * cell, float(j) * cell, noise)
		if breathe.is_valid():
			breathe.call()
	for name: Variant in places:
		var pl: Dictionary = places[name]
		var at: Vector2 = pl["at"]
		var size: AABB = pl["size"]
		var reach := maxf(size.size.x, size.size.z) * 50.0 + kind.pad
		var level := _grid_height(at.x, at.y)
		for j in range(maxi(0, int((at.y - reach - 2.0) / cell)), mini(nz, int((at.y + reach + 2.0) / cell) + 1)):
			for i in range(maxi(0, int((at.x - reach - 2.0) / cell)), mini(nx, int((at.x + reach + 2.0) / cell) + 1)):
				var d := Vector2(float(i) * cell, float(j) * cell).distance_to(at)
				var k := 1.0 - smoothstep(reach, reach + 2.0, d)
				heights[j * nx + i] = lerpf(heights[j * nx + i], maxf(level, 0.0), k)
		pl["level"] = maxf(level, 0.0)


func _grid_height(x: float, z: float) -> float:
	if heights.is_empty():
		return 0.0
	var fx := clampf(x / cell, 0.0, float(nx - 1))
	var fz := clampf(z / cell, 0.0, float(nz - 1))
	var i := mini(int(fx), nx - 2)
	var j := mini(int(fz), nz - 2)
	var u := fx - float(i)
	var v := fz - float(j)
	var a := lerpf(heights[j * nx + i], heights[j * nx + i + 1], u)
	var b := lerpf(heights[(j + 1) * nx + i], heights[(j + 1) * nx + i + 1], u)
	return lerpf(a, b, v)


## What stands on the ground at [param x], [param z] (meters, the table's own): the ground's top, or the water's where it is
## under it. Off the board, the table's.
func height_at(x: float, z: float) -> float:
	var at := (Vector2(x, z) - kind.corner()) * 100.0
	if at.x < 0.0 or at.y < 0.0 or at.x > kind.size.x or at.y > kind.size.y:
		return 0.0
	return (kind.thick + maxf(_grid_height(at.x, at.y), -kind.water_down)) * 0.01


# --- building

## The board built: its ground, its water, its woods and its places, under one node (meters, standing on the table). Safe on a
## worker: nothing here needs the tree. [param breathe] is called now and then in its long loops.
func build(breathe := Callable()) -> Node3D:
	var root := Node3D.new()
	root.name = "Diorama"
	for d: Dictionary in spec["places"]:
		if not (d.get("thing") is Dictionary):
			continue
		# ...made safe here, from the thing as written (never from a sanitized one read back)
		var safe := Props.sanitize({"things": [d["thing"]], "materials": spec["materials"]}, [])
		if (safe["things"] as Array).is_empty():
			continue
		var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed_value, String(d["name"]), "place"]))
		# (its rig: what brings its own lights on, [PropRig])
		places[String(d["name"])] = {"rig": PropRig.new(b), "node": b["node"], "size": b["size"],
			"at": Vector2(d["at"][0], d["at"][1]),
			"turn": float(d["turn"])}
	_heights(breathe)
	root.add_child(_ground_mesh())
	if not _inside():
		root.add_child(_water_mesh())
	var woods := _woods(breathe)
	if woods != null:
		root.add_child(woods)
	for name: Variant in places:
		var pl: Dictionary = places[name]
		var n: Node3D = pl["node"]
		var w := kind.world_of(pl["at"])
		n.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(pl["turn"]))),
			Vector3(w.x, (kind.thick + float(pl.get("level", 0.0))) * 0.01, w.y))
		n.name = String(name).validate_node_name()
		root.add_child(n)
	_scenery = _scenery_mesh()
	return root


## Whether anything built on the board - a place's model, never its ground - stands between [param from] and [param to] (meters,
## the table's space).
func blocks(from: Vector3, to: Vector3) -> bool:
	if _scenery == null or from.distance_to(to) < 1e-4:
		return false
	var hit := Work._ray(_scenery, from, (to - from).normalized())
	return not hit.is_empty() and from.distance_to(hit["position"]) < from.distance_to(to)


# Every place's model's faces, where it stands on the board, as one ray mesh; null for none.
func _scenery_mesh() -> TriangleMesh:
	var faces := PackedVector3Array()
	for name: Variant in places:
		var top: Node3D = (places[name] as Dictionary)["node"]
		var todo: Array[Node] = [top]
		while not todo.is_empty():
			var n: Node = todo.pop_back()
			todo.append_array(n.get_children())
			var mi := n as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var xf := mi.transform
			var up := mi.get_parent()
			while up != null and up != top.get_parent() and up is Node3D:
				xf = (up as Node3D).transform * xf
				up = up.get_parent()
			for q in MeshFaces.of(mi.mesh):
				faces.append(xf * q)
	return Work._ray_mesh(faces) if not faces.is_empty() else null


## Whether the board is the inside of somewhere ([constant LandKind.GROUNDS]).
func _inside() -> bool:
	return Props.word(spec.get("ground"), "land") == "floor"


func _color(key: String) -> Color:
	return Color.from_string(String((spec["colors"] as Dictionary).get(key, "#808080")), Color.GRAY)


func _ground_mesh() -> MeshInstance3D:
	var high := kind.hill_most()
	var noise := FastNoiseLite.new()
	noise.seed = hash([seed_value, "flock"])
	noise.frequency = 0.09
	var grass := _color("grass")
	var dry := grass.lerp(kind.paint("dry"), 0.45)
	var earth := _color("earth")
	var stone := _color("stone")
	var road := _color("road")
	var floor := _color("floor")
	var inside := _inside()
	var bed := kind.paint("bed")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c0 := kind.corner()
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	verts.resize(nx * nz)
	cols.resize(nx * nz)
	for j in nz:
		for i in nx:
			var x := float(i) * cell
			var z := float(j) * cell
			var h := heights[j * nx + i]
			var gx := (heights[j * nx + mini(i + 1, nx - 1)] - heights[j * nx + maxi(i - 1, 0)]) / (2.0 * cell)
			var gz := (heights[mini(j + 1, nz - 1) * nx + i] - heights[maxi(j - 1, 0) * nx + i]) / (2.0 * cell)
			var slope := Vector2(gx, gz).length()
			var patch := noise.get_noise_2d(x, z) * 0.5 + 0.5
			var c := grass.lerp(dry, smoothstep(0.55, 0.85, patch) * 0.8 + clampf(h / high, 0.0, 1.0) * 0.3)
			# ...a floor is its own paint, worn a little paler where feet go and darker in the corners of the years
			if inside:
				c = floor.lerp(floor.lightened(0.12), smoothstep(0.45, 0.9, patch) * 0.6).lerp(floor.darkened(0.15),
					smoothstep(0.4, 0.05, patch) * 0.5)
			c = c.lerp(stone, smoothstep(0.55, 1.1, slope))
			for hl: Dictionary in spec["hills"]:
				if float(hl["rough"]) > 0.0 and Vector2(x, z).distance_to(Vector2(hl["at"][0], hl["at"][1])) \
					< float(hl["radius"]) * 0.8:
					c = c.lerp(stone, float(hl["rough"]) * smoothstep(0.25, 0.6, slope + patch * 0.3))
			if h < 0.1 and not inside:
				c = c.lerp(earth, smoothstep(0.1, -0.3, h))
			if h < -kind.water_down:
				c = c.lerp(bed, 0.8)
			for rd: Dictionary in spec["roads"]:
				var d := _to_path(Vector2(x, z), rd["path"])
				var half := float(rd["width"]) * 0.5
				if d < half + 0.6 and h > -0.2:
					c = c.lerp(road, (1.0 - smoothstep(half - 0.4, half + 0.6, d)) * (0.85 + patch * 0.15))
			# ...flock is never one flat color: a fleck of light and dark in every cell
			var fleck := fposmod(sin(float(i) * 12.9898 + float(j) * 78.233) * 43758.5453, 1.0)
			c = c.darkened(0.06 * fleck) if fleck < 0.5 else c.lightened(0.05 * (fleck - 0.5))
			var w := c0 + Vector2(x, z) * 0.01
			verts[j * nx + i] = Vector3(w.x, (kind.thick + h) * 0.01, w.y)
			cols[j * nx + i] = c
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			for k: Variant in [a, a + 1, a + nx, a + 1, a + nx + 1, a + nx]:
				st.set_color(cols[k])
				st.add_vertex(verts[k])
	# ...the board's edge, from the ground's own edge down to the table: painted as a modeler paints one
	var edge := kind.paint("edge")
	var rim: Array = []
	for i in nx:
		rim.append(i)
	for j in range(1, nz):
		rim.append(j * nx + nx - 1)
	for i in range(nx - 2, -1, -1):
		rim.append((nz - 1) * nx + i)
	for j in range(nz - 2, 0, -1):
		rim.append(j * nx)
	rim.append(0)
	for k in rim.size() - 1:
		var a: Vector3 = verts[rim[k]]
		var b: Vector3 = verts[rim[k + 1]]
		var a0 := Vector3(a.x, 0.0, a.z)
		var b0 := Vector3(b.x, 0.0, b.z)
		for v: Variant in [a, b0, b, a, a0, b0]:
			st.set_color(edge)
			st.add_vertex(v)
	st.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.97
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# ...a floor is dry and plain, and catches the lamps a little: no flock on it
	if inside:
		mat.roughness = 0.82
		mesh.material_override = mat
		mesh.name = "Ground"
		return mesh
	# ...flock: a fine grain of light and dark over every color, and its own little bumps for the light to catch, seen close
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * float(kind.row["grain"])
	mat.detail_enabled = true
	mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	mat.detail_albedo = _flock_texture(false)
	mat.normal_enabled = true
	mat.normal_scale = 0.6
	mat.normal_texture = _flock_texture(true)
	mesh.material_override = mat
	mesh.name = "Ground"
	return mesh


## Flock's grain as a texture: bright where it is fine and loose, darker in its clumps; or the same as bumps ([param bumps]).
func _flock_texture(bumps: bool) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = hash([seed_value, "flock grain"])
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.09
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = 3
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = n
	if bumps:
		tex.as_normal_map = true
		tex.bump_strength = 6.0
	else:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.72, 0.72, 0.7))
		ramp.set_color(1, Color(1.0, 1.0, 0.98))
		tex.color_ramp = ramp
	return tex


## The water: one flat sheet of resin a little under the flat ground, seen only where the ground is cut deeper than it.
func _water_mesh() -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = kind.size * 0.01 - Vector2(0.002, 0.002)
	var mesh := MeshInstance3D.new()
	mesh.mesh = quad
	mesh.position = Vector3(kind.middle.x, (kind.thick - kind.water_down) * 0.01, kind.middle.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _color("water")
	mat.roughness = 0.06
	mat.metallic_specular = 0.8
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mesh.material_override = mat
	mesh.name = "Water"
	return mesh


## One tree stood in a wood: where (centimeters), the ground there over the flat board, how tall, its turn and its shade.
class Stood:
	var at := Vector2.ZERO
	var ground := 0.0
	var tall := 0.0
	var turn := 0.0
	var shade := 1.0


## Every wood's trees, by sort: none off the board, in water, on a way or under a place.
func planted(breathe := Callable()) -> Dictionary[String, Array]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "woods"])
	var most := int(kind.row["trees"])
	var out: Dictionary[String, Array] = {}
	var count := 0
	for d: Dictionary in spec["woods"]:
		var list: Array = out.get_or_add(String(d["sort"]), [])
		for k in int(d["trees"]):
			if count >= most:
				break
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * float(d["radius"])
			var at := Vector2(d["at"][0], d["at"][1]) + Vector2(cos(a), sin(a)) * r
			if at.x < 1.0 or at.y < 1.0 or at.x > kind.size.x - 1.0 or at.y > kind.size.y - 1.0:
				continue
			var h := _grid_height(at.x, at.y)
			if h < 0.0 or _on_way(at) or _under_place(at):
				continue
			var tree := Stood.new()
			tree.at = at
			tree.ground = h
			tree.tall = float(d["tall"]) * rng.randf_range(0.75, 1.25)
			tree.shade = rng.randf_range(0.8, 1.15)
			tree.turn = rng.randf() * TAU
			list.append(tree)
			count += 1
		if breathe.is_valid():
			breathe.call()
	return out


## The woods: a model railway's - a trunk and clumps of flock - one mesh a sort drawn many times; null for none.
func _woods(breathe: Callable) -> Node3D:
	var root := Node3D.new()
	root.name = "Woods"
	var trees := planted(breathe)
	for sort in trees:
		var list: Array = trees[sort]
		if list.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = _tree_mesh(sort)
		mm.instance_count = list.size()
		for k in list.size():
			var t: Stood = list[k]
			var w := kind.world_of(t.at)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, t.turn).scaled(Vector3.ONE * t.tall * 0.01),
				Vector3(w.x, (kind.thick + t.ground) * 0.01, w.y)))
			mm.set_instance_color(k, Color(t.shade, t.shade, t.shade * 0.95))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
		mmi.material_override = mat
		root.add_child(mmi)
	if root.get_child_count() == 0:
		root.free()
		return null
	return root


func _on_way(at: Vector2) -> bool:
	for rd: Dictionary in spec["roads"]:
		if _to_path(at, rd["path"]) < float(rd["width"]) * 0.5 + 0.8:
			return true
	for rv: Dictionary in spec["rivers"]:
		if _to_path(at, rv["path"]) < float(rv["width"]) * 0.5 + 1.0:
			return true
	return false


func _under_place(at: Vector2) -> bool:
	for name: Variant in places:
		var pl: Dictionary = places[name]
		var size: AABB = pl["size"]
		if at.distance_to(pl["at"]) < maxf(size.size.x, size.size.z) * 50.0 + kind.pad:
			return true
	return false


## One tree of [param sort] a unit tall (scaled to its height where it stands), colored by its vertices.
func _tree_mesh(sort: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var made: Dictionary = kind.row["sorts"][sort]
	for c: Dictionary in made["cones"]:
		var base := _point(c["at"])
		_cone(st, base, base + Vector3(float(c["lean"][0]), float(c["tall"]), float(c["lean"][1])), float(c["wide"][0]), float(c["wide"][1]),
			int(c["sides"]), _lit(c))
	for l: Dictionary in made["lumps"]:
		_lump(st, _point(l["at"]), float(l["radius"]), _lit(l), float(l["turn"]))
	st.generate_normals()
	return st.commit()


static func _point(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), float(v[2]))


static func _lit(part: Dictionary) -> Color:
	return Color(String(part["color"])).lightened(float(part["light"]))


## A cone, or a stick, from [param base], [param r0] wide there, to [param top], [param r1] wide there.
static func _cone(st: SurfaceTool, base: Vector3, top: Vector3, r0: float, r1: float, sides: int, c: Color) -> void:
	for s in sides:
		var a0 := TAU * float(s) / float(sides)
		var a1 := TAU * float(s + 1) / float(sides)
		var p0 := base + Vector3(cos(a0), 0, sin(a0)) * r0
		var p1 := base + Vector3(cos(a1), 0, sin(a1)) * r0
		var q0 := top + Vector3(cos(a0), 0, sin(a0)) * r1
		var q1 := top + Vector3(cos(a1), 0, sin(a1)) * r1
		for v: Variant in [p0, q0, p1, p1, q0, q1]:
			st.set_color(c)
			st.add_vertex(v)


## A clump of flock: a lumpy ball, its bumps turned by [param k].
static func _lump(st: SurfaceTool, mid: Vector3, r: float, c: Color, k: float) -> void:
	var rings := 6
	var segs := 9
	var pts: Array[PackedVector3Array] = []
	for i in rings + 1:
		var ring := PackedVector3Array()
		var phi := PI * float(i) / float(rings)
		for j in segs:
			var th := TAU * float(j) / float(segs)
			var bump := 1.0 + 0.16 * sin(th * 3.0 + k) * sin(phi * 2.0 + k * 0.7)
			ring.append(mid + Vector3(sin(phi) * cos(th), cos(phi) * 0.8, sin(phi) * sin(th)) * r * bump)
		pts.append(ring)
	for i in rings:
		for j in segs:
			var a: Vector3 = pts[i][j]
			var b: Vector3 = pts[i][(j + 1) % segs]
			var cc: Vector3 = pts[i + 1][j]
			var d: Vector3 = pts[i + 1][(j + 1) % segs]
			var shade := c.darkened(0.25 * float(i) / float(rings))
			for v: Variant in [a, b, cc, b, d, cc]:
				st.set_color(shade)
				st.add_vertex(v)


# --- what dice meet, and what the model maker is shown

## The board drawn from straight above as a plan ([param px] pixels across): the ground's colors and shading, and each place
## a dot. Safe on a worker.
func plan_image(px := 780) -> Image:
	var high := kind.hill_most()
	if heights.is_empty():
		for p: Variant in spec["places"]:
			if (p as Dictionary).get("thing") is Dictionary and not places.has(String(p["name"])):
				places[String(p["name"])] = {"node": null, "size": _guess_size(p["thing"]), "at": Vector2(p["at"][0], p["at"][1]),
					"turn": float(p["turn"])}
		_heights(Callable())
	var w := px
	var h := int(float(px) * kind.size.y / kind.size.x)
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var grass := _color("grass")
	var water := _color("water")
	var road := _color("road")
	for y in h:
		for x in w:
			var cx := float(x) / float(w) * kind.size.x
			var cz := float(y) / float(h) * kind.size.y
			var ht := _grid_height(cx, cz)
			var c := grass.lerp(kind.paint("high"), clampf(ht / high, 0.0, 1.0))
			var e := _grid_height(cx - 0.6, cz - 0.6) - ht
			c = c.lightened(clampf(e * 0.25, 0.0, 0.3)) if e > 0.0 else c.darkened(clampf(-e * 0.25, 0.0, 0.35))
			if ht < -kind.water_down:
				c = water
			img.set_pixel(x, y, c)
	for rd: Dictionary in spec["roads"]:
		_stroke(img, rd["path"], float(rd["width"]), road)
	for wd: Dictionary in spec["woods"]:
		_disc(img, Vector2(wd["at"][0], wd["at"][1]), float(wd["radius"]), kind.paint("woods"), 0.55)
	for p: Variant in spec["places"]:
		_disc(img, Vector2(p["at"][0], p["at"][1]), 2.4, kind.paint("mark"), 1.0)
	# ...a line every 10 cm, for measuring by
	for x in range(0, int(kind.size.x) + 1, 10):
		for y in h:
			var px_x := mini(int(float(x) / kind.size.x * float(w)), w - 1)
			img.set_pixel(px_x, y, img.get_pixel(px_x, y).darkened(0.35))
	for z in range(0, int(kind.size.y) + 1, 10):
		for x in w:
			var px_y := mini(int(float(z) / kind.size.y * float(h)), h - 1)
			img.set_pixel(x, px_y, img.get_pixel(x, px_y).darkened(0.35))
	return img


static func _guess_size(thing: Dictionary) -> AABB:
	var r := 4.0
	for p: Variant in thing.get("parts", []):
		var s: Variant = (p as Dictionary).get("size")
		if s is Array and (s as Array).size() >= 3:
			r = maxf(r, maxf(float(s[0]), float(s[2])))
		r = maxf(r, float((p as Dictionary).get("radius", 0.0)) * 2.0)
	return AABB(Vector3.ZERO, Vector3(r, r, r) * 0.01)


func _disc(img: Image, at: Vector2, r: float, c: Color, a: float) -> void:
	var k := float(img.get_width()) / kind.size.x
	var mid := at * k
	var rp := r * k
	for y in range(maxi(0, int(mid.y - rp)), mini(img.get_height(), int(mid.y + rp) + 1)):
		for x in range(maxi(0, int(mid.x - rp)), mini(img.get_width(), int(mid.x + rp) + 1)):
			if Vector2(x, y).distance_to(mid) <= rp:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, a))


func _stroke(img: Image, path: Array, width: float, c: Color) -> void:
	for i in path.size() - 1:
		var a := Vector2(path[i][0], path[i][1])
		var b := Vector2(path[i + 1][0], path[i + 1][1])
		var n := maxi(int(a.distance_to(b) / 0.8), 1)
		for s in n + 1:
			_disc(img, a.lerp(b, float(s) / float(n)), width * 0.5, c, 0.9)
