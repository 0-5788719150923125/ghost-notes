extends RefCounted
class_name FigurePlace

## FigurePlace - a voiced cartoon's place made of props, drawn in its 3D figures' look ([FigureLook]) so the set and the cast are
## one picture ([AnimationPart] where its Format card's Cast says `figures` and its Set says `props`). The props are the library's
## ([ThingLibrary]) that the place's words name ([method matched]); they stand in a row behind the cast on a floor before a wall,
## the small ones on the first table-high thing among them ([method laid]); the floor's and the wall's colors are the place's
## painted picture's where it has one. Seen by a camera tilted down a little, its floor's line where the cast's feet stand
## ([constant CartoonMotion.GROUND]) and a body of [constant TALL] as tall as the cast is drawn, so the figures stand in it.
##
## Drawn once into a viewport of its own, its picture the stage's set; an export draws it larger ([constant SIZE]). Built on a
## worker the first time a cartoon asks for it ([method made]), again when a prop is refined or the look changes.
##
## Test: tests/world/figure_place_check.gd.

## The height a body of the cast stands for (cm): how tall it is drawn, [constant CartoonMotion.TALL] of the set's height.
const TALL := 170.0
## How far behind the cast the props stand, and the wall (cm, along the floor).
const BACK := 230.0
const WALL := 360.0
## The camera's tilt down (degrees).
const TILT := 14.0
## Smaller than this (cm tall, and across) a thing is set on a table-high one: and a thing whose top is in this band (cm), as
## wide as [constant TABLE_WIDE], is one.
const SMALL := 45.0
const TABLE := Vector2(50.0, 130.0)
const TABLE_WIDE := 50.0
## The room left between things standing side by side (cm), and the share of the set's width they stand across at most.
const GAP := 30.0
const ACROSS := 0.9
## The picture's size (px): live, and an export's.
const SIZE := {"live": Vector2i(1280, 720), "export": Vector2i(1920, 1080)}
## The floor's and the wall's colors where the place has no picture.
const FLOOR := Color(0.54, 0.46, 0.38)
const WALL_COLOR := Color(0.79, 0.72, 0.6)

## What it stands: the props' names, in the library.
var things: Array = []
var key := 0
var node: SubViewport = null
var _built := {}

static var _building := {}           # key -> {box, task}
static var _lock := Mutex.new()


func _init(built: Dictionary, k: int) -> void:
	_built = built
	things = built.get("things", [])
	key = k


## The names of [param names] (the library's) that [param words] name: the whole name, or its last word, alone - a word in the
## plural names it too. One thing for each last word, the first named whole else the first in [param names].
static func matched(words: String, names: Array) -> Array:
	var said := " %s " % _plain(words)
	var whole := {}
	var by_last := {}
	for n: Variant in names:
		var plain := _plain(String(n).replace("-", " ")).strip_edges()
		var parts := plain.split(" ", false)
		if parts.is_empty():
			continue
		var last := parts[parts.size() - 1]
		var core := " ".join(parts.slice(1)) if parts[0] in ["a", "an", "the"] and parts.size() > 1 else plain
		if said.contains(" %s " % core) or said.contains(" %ss " % core):
			whole[last] = whole.get(last, String(n))
		elif said.contains(" %s " % last) or said.contains(" %ss " % last) or (last.ends_with("s")
				and said.contains(" %s " % last.trim_suffix("s"))):
			by_last[last] = by_last.get(last, String(n))
	var out: Array = []
	for last: Variant in by_last.keys() + whole.keys():
		var n := String(whole[last] if whole.has(last) else by_last[last])
		if not out.has(n):
			out.append(n)
	return out


## Where each thing of [param sizes] (`{name: Vector3}`, its size in cm) stands on a set [param wide] cm across: `{name:
## Vector3}`, the middle of its foot (cm; x across from the set's middle, y up from the floor, z toward the viewer). Big things in
## a row [constant BACK] behind the cast, spread across [constant ACROSS] of it in an order [param seed] picks, a second row
## behind where they will not fit; small things side by side on the first table-high thing, else on the floor at the set's sides.
static func laid(sizes: Dictionary, wide: float, seed: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(["figure-place", seed])
	var big: Array = []
	var small: Array = []
	for n: Variant in sizes:
		var s: Vector3 = sizes[n]
		(small if s.y < SMALL and maxf(s.x, s.z) < SMALL * 1.5 else big).append(String(n))
	big.sort()
	small.sort()
	for i in range(big.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: Variant = big[i]
		big[i] = big[j]
		big[j] = t
	var out := {}
	var room := wide * ACROSS
	var rows: Array = [[]]
	var used := 0.0
	for n: String in big:
		var w := (sizes[n] as Vector3).x
		if used + w > room and not (rows.back() as Array).is_empty():
			rows.append([])
			used = 0.0
		(rows.back() as Array).append(n)
		used += w + GAP
	for k in rows.size():
		var row: Array = rows[k]
		var sum := 0.0
		for n: String in row:
			sum += (sizes[n] as Vector3).x
		var gap := clampf((room - sum) / maxf(1.0, float(row.size())), GAP, GAP * 4.0) if row.size() > 0 else 0.0
		var x := -(sum + gap * float(row.size() - 1)) * 0.5
		for n: String in row:
			var s: Vector3 = sizes[n]
			out[n] = Vector3(x + s.x * 0.5, 0.0, -BACK - float(k) * (SMALL + 60.0) - s.z * 0.5)
			x += s.x + gap
	var table := ""
	for n: String in big:
		var s: Vector3 = sizes[n]
		if s.y >= TABLE.x and s.y <= TABLE.y and s.x >= TABLE_WIDE:
			table = n
			break
	var left := small.duplicate()
	if not table.is_empty():
		var top: Vector3 = out[table] + Vector3(0.0, (sizes[table] as Vector3).y, 0.0)
		var span := (sizes[table] as Vector3).x * 0.8
		var sum := 0.0
		var on: Array = []
		for n: String in small:
			if sum + (sizes[n] as Vector3).x > span:
				break
			on.append(n)
			sum += (sizes[n] as Vector3).x
		var gap := (span - sum) / float(on.size() + 1)
		var x := top.x - span * 0.5 + gap
		for n: String in on:
			var s: Vector3 = sizes[n]
			out[n] = Vector3(x + s.x * 0.5, top.y, top.z + r.randf_range(-0.15, 0.15) * (sizes[table] as Vector3).z)
			x += s.x + gap
			left.erase(n)
	for i in left.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		out[left[i]] = Vector3(side * wide * (0.42 - 0.06 * floorf(float(i) * 0.5)), 0.0, -BACK * 0.4)
	return out


## The floor's and the wall's colors from the place's painted picture at [param path]: its lowest band's and its upper half's,
## [constant FLOOR] and [constant WALL_COLOR] where it has none.
static func colors_of(path: String) -> Array:
	if path.is_empty() or not FileAccess.file_exists(path):
		return [FLOOR, WALL_COLOR]
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return [FLOOR, WALL_COLOR]
	img.resize(32, 18, Image.INTERPOLATE_BILINEAR)
	var low := Color(0, 0, 0, 0)
	var high := Color(0, 0, 0, 0)
	for y in 18:
		for x in 32:
			if y >= 15:
				low += img.get_pixel(x, y)
			elif y < 9:
				high += img.get_pixel(x, y)
	return [Color(low.r / 96.0, low.g / 96.0, low.b / 96.0), Color(high.r / 288.0, high.g / 288.0, high.b / 288.0)]


## The place standing props [param names] in [param look], its colors from the picture at [param picture], laid by [param seed]
## for a set of shape [param aspect] (width over height): built now where [param now] says (a render's), else on a worker - null
## while it is being built.
static func made(names: Array, look: String, picture: String, seed: int, aspect: float, now := false) -> FigurePlace:
	var stamps: Array = names.map(func(n: Variant) -> String: return ThingLibrary.stamp(String(n)))
	var k := hash([names, stamps, look, picture, seed, snappedf(aspect, 0.01)])
	var kept := {}
	for n: Variant in names:
		kept[String(n)] = ThingLibrary.held(String(n))
	if now:
		return FigurePlace.new(build(kept, look, picture, seed, aspect), k)
	_lock.lock()
	var b: Dictionary = _building.get(k, {})
	_lock.unlock()
	if b.is_empty():
		_sweep()
		var box := {}
		var task := WorkerThreadPool.add_task(func() -> void: box["place"] = FigurePlace.build(kept, look, picture, seed, aspect),
			false, "figure place")
		_lock.lock()
		_building[k] = {"box": box, "task": task}
		_lock.unlock()
		return null
	if not WorkerThreadPool.is_task_completed(int(b["task"])):
		return null
	WorkerThreadPool.wait_for_task_completion(int(b["task"]))
	_lock.lock()
	_building.erase(k)
	_lock.unlock()
	return FigurePlace.new((b["box"] as Dictionary).get("place", {}), k)


# Places built for what is asked no longer, freed.
static func _sweep() -> void:
	_lock.lock()
	var done: Array = []
	for k: Variant in _building:
		if WorkerThreadPool.is_task_completed(int((_building[k] as Dictionary)["task"])):
			done.append(k)
	var gone: Array = done.map(func(k: Variant) -> Dictionary: return _building[k])
	for k: Variant in done:
		_building.erase(k)
	_lock.unlock()
	for b: Dictionary in gone:
		WorkerThreadPool.wait_for_task_completion(int(b["task"]))
		var root: Variant = ((b["box"] as Dictionary).get("place", {}) as Dictionary).get("root")
		if root is Node3D:
			(root as Node3D).free()


## The place's 3D scene, built from [param kept] (`{name: entry}`, each a prop as the library keeps it: `{thing, materials}`):
## `{root, things}` - its props as one mesh and its floor and wall as another, in look [param look] ([method made] has the rest).
static func build(kept: Dictionary, look: String, picture: String, seed: int, aspect: float) -> Dictionary:
	var h := TALL / CartoonMotion.TALL
	var wide := h * aspect
	var meshes := {}
	var sizes := {}
	for n: Variant in kept:
		var got := _surfaces_of(String(n), kept[n] as Dictionary, seed)
		if got.is_empty():
			continue
		var cm: PackedVector3Array = got[0]
		var lo := cm[0]
		var hi := cm[0]
		for p: Vector3 in cm:
			lo = lo.min(p)
			hi = hi.max(p)
		var foot := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
		for i in cm.size():
			cm[i] -= foot
		meshes[String(n)] = got
		sizes[String(n)] = hi - lo
	var at := laid(sizes, wide, seed)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for n: String in meshes:
		var got: Array = meshes[n]
		var from := verts.size()
		for p: Vector3 in (got[0] as PackedVector3Array):
			verts.append((p + (at[n] as Vector3)) / 100.0)
		normals.append_array(got[1] as PackedVector3Array)
		colors.append_array(got[3] as PackedColorArray)
		for i: int in (got[2] as PackedInt32Array):
			index.append(from + i)
	var root := Node3D.new()
	root.name = "Place"
	var ink := ShaderMaterial.new()
	ink.shader = load(FigureBuild.INK)
	ink.set_shader_parameter("px", FigureBuild.INK_PX)
	if not verts.is_empty():
		root.add_child(_mesh_of(verts, normals, colors, index, ink))
	var shades: Array = colors_of(picture)
	var w := wide / 100.0 * 1.5
	var back := WALL / 100.0
	var tall := h / 100.0 * 2.0
	var room := PackedVector3Array([Vector3(-w, 0, 2.0), Vector3(w, 0, 2.0), Vector3(w, 0, -back), Vector3(-w, 0, -back),
		Vector3(-w, 0, -back), Vector3(w, 0, -back), Vector3(w, tall, -back), Vector3(-w, tall, -back)])
	var room_n := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.BACK, Vector3.BACK, Vector3.BACK,
		Vector3.BACK])
	var room_c := PackedColorArray()
	for i in 8:
		room_c.append(shades[0] if i < 4 else shades[1])
	root.add_child(_mesh_of(room, room_n, room_c, PackedInt32Array([0, 2, 1, 0, 3, 2, 4, 6, 5, 4, 7, 6]), null))
	FigureLook.apply({"node": root}, look)
	return {"root": root, "things": meshes.keys()}


## Its picture: drawn once into a viewport added under [param host] (in the tree), [constant SIZE]'s for a live show or an export.
func texture(host: Node) -> Texture2D:
	if node == null:
		var size: Vector2i = SIZE["export" if Graphics.exporting() else "live"]
		node = SubViewport.new()
		node.name = "Place"
		node.own_world_3d = true
		node.msaa_3d = Viewport.MSAA_4X
		node.size = size
		node.render_target_update_mode = SubViewport.UPDATE_ONCE
		var root: Node3D = _built["root"] if _built.get("root") is Node3D else Node3D.new()
		node.add_child(root)
		root.add_child(camera_for(float(size.x) / float(size.y)))
		host.add_child(node)
	return node.get_texture()


## The camera that sees the place as the cast is drawn on a set of shape [param aspect]: orthographic, tilted down [constant
## TILT], the floor under the cast at [constant CartoonMotion.GROUND] of its height and a body [constant TALL] cm tall [constant
## CartoonMotion.TALL] of it.
static func camera_for(aspect: float) -> Camera3D:
	var h := TALL / CartoonMotion.TALL / 100.0
	var tilt := deg_to_rad(TILT)
	var up := Vector3(0.0, cos(tilt), -sin(tilt))
	var back := Vector3(0.0, sin(tilt), cos(tilt))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = h
	cam.near = 0.05
	cam.far = 40.0
	cam.position = up * (CartoonMotion.GROUND - 0.5) * h + back * 12.0
	cam.rotation = Vector3(-tilt, 0.0, 0.0)
	return cam


func free_node() -> void:
	if node != null:
		node.queue_free()
		node = null
	elif _built.get("root") is Node3D:
		(_built["root"] as Node3D).free()
	_built = {}


# Prop [param src] (as the library keeps it) built and read as one mesh (cm): `[points, normals, index, colors]`, [] where it
# will not build.
static func _surfaces_of(name: String, src: Dictionary, seed: int) -> Array:
	if not (src.get("thing") is Dictionary):
		return []
	var safe := Props.sanitize({"things": [src["thing"]], "materials": src.get("materials", {})}, [])
	if (safe["things"] as Array).is_empty():
		return []
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], absi(hash([name, seed])) % 100000)
	var root: Node = b["node"]
	var got := FigureWear.surfaces(b, root)
	root.free()
	return got if not (got[0] as PackedVector3Array).is_empty() else []


# One mesh of points [param verts] (m) in the figures' flat-color shader, colored by [param colors], inked by [param ink] (none:
# null).
static func _mesh_of(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, index: PackedInt32Array,
		ink: ShaderMaterial) -> MeshInstance3D:
	var rest := PackedFloat32Array()
	rest.resize(verts.size() * 3)
	for i in verts.size():
		rest[i * 3] = verts[i].x
		rest[i * 3 + 1] = verts[i].y
		rest[i * 3 + 2] = verts[i].z
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	arrays[Mesh.ARRAY_CUSTOM0] = rest
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := ShaderMaterial.new()
	mat.shader = load(FigureBuild.CEL)
	mat.set_shader_parameter("color", Color.WHITE)
	mat.set_shader_parameter("shade", FigureBuild.SHADE)
	mat.set_shader_parameter("tinted", true)
	mat.next_pass = ink
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _plain(s: String) -> String:
	var out := ""
	for c in s.to_lower():
		out += c if (c >= "a" and c <= "z") or (c >= "0" and c <= "9") else " "
	return out
