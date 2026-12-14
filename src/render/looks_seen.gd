extends RefCounted
class_name LooksSeen

## LooksSeen - the kinds of material the shows of this machine have been drawn with, remembered from one launch to the next, so
## each can be readied before a show asks for it ([ShadersAhead]).
##
## The engine writes a shader for every set of switches a plain material is made with (its culling, its transparency, what it has
## on), and ghost writes shaders of its own (a sheet's bend, an ornament's code). Each is loaded as the first material of it is
## made, on the app's thread, a tenth of a second at a time. What a show uses is found by looking at it ([method of]), never
## listed by hand.
##
## A look is `{"on": {switch: value}}`, a plain material's switches that are not the engine's own, or `{"code": shader}`. [method
## remember] adds those of a show to the file, the newest first, at most [constant MOST]; [method material] makes one again.

## The most looks kept: those not seen for longest go.
const MOST := 120
const PATH := "user://cache/looks_seen.json"
## Where they are kept. A test gives its own: the author's is written only by a launch that may ([method Files.authors_writable]).
static var path := PATH

static var _shaders := {}   # its code -> the one shader of it ([method shader_of])
static var _lock := Mutex.new()
static var _plain := {}   # a plain material's own switches, read off a new one


## Every look the things under [param root] are drawn with, each once.
static func of(root: Node) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		for found in _materials(node as GeometryInstance3D):
			var m := found
			while m != null and not seen.has(m):
				seen[m] = true
				var look := _look(m)
				if not look.is_empty() and not seen.has(look):
					seen[look] = true
					out.append(look)
				m = m.next_pass
	return out


## What is kept, the newest first.
static func kept() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	for look: Variant in (read as Array if read is Array else []):
		if look is Dictionary:
			out.append(look)
	return out


## [param looks] kept, before those kept already. Nothing is written where all of them were.
static func remember(looks: Array[Dictionary]) -> void:
	if path == PATH and not Files.authors_writable():
		return
	var was := kept()
	var known := {}
	for look in was:
		known[_key(look)] = true
	var now: Array[Dictionary] = []
	var fresh := false
	var put := {}
	for look in looks + was:
		var key := _key(look)
		if put.has(key) or now.size() >= MOST:
			continue
		put[key] = true
		fresh = fresh or not known.has(key)
		now.append(look)
	if fresh:
		Files.write_json(path, now)


## Look [param look] as a file says it (a whole number read back is a float), to tell it from another.
static func _key(look: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(look)), "", true)


## The one shader of code [param code]: whoever writes a shader as the app runs takes it from here, so one readied before a show
## is the show's own. On any thread.
static func shader_of(code: String) -> Shader:
	_lock.lock()
	var got: Shader = _shaders.get(code)
	if got == null:
		if _shaders.size() >= MOST * 2:
			_shaders.clear()
		got = Shader.new()
		got.code = code
		_shaders[code] = got
	_lock.unlock()
	return got


## A material of look [param look], null for none.
static func material(look: Dictionary) -> Material:
	if look.get("code") is String:
		var own := ShaderMaterial.new()
		own.shader = shader_of(String(look["code"]))
		return own
	if not look.get("on") is Dictionary:
		return null
	var plain := StandardMaterial3D.new()
	var switches := _switches()
	for k: String in look["on"]:
		if switches.has(k):
			plain.set(k, type_convert(look["on"][k], typeof(switches[k])))
	return plain


static func _look(m: Material) -> Dictionary:
	if m is ShaderMaterial:
		var shader := (m as ShaderMaterial).shader
		# (one of the app's files is loaded by its path)
		return {"code": shader.code} if shader != null and shader.resource_path.is_empty() and not shader.code.is_empty() else {}
	if not m is StandardMaterial3D:
		return {}
	var on := {}
	var switches := _switches()
	for k: String in switches:
		var v: Variant = m.get(k)
		if v != switches[k]:
			on[k] = v
	return {"on": on}


## A plain material's switches as a new one has them: what is on or off, or one of a few.
static func _switches() -> Dictionary:
	if _plain.is_empty():
		var plain := StandardMaterial3D.new()
		var out := {}
		for p in plain.get_property_list():
			var type := int(p["type"])
			if int(p["usage"]) & PROPERTY_USAGE_STORAGE and (type == TYPE_BOOL or type == TYPE_INT) and p["name"] \
				!= "render_priority" \
					and p["name"] != "resource_local_to_scene":
				out[String(p["name"])] = plain.get(p["name"])
		_plain = out
	return _plain


static func _materials(node: GeometryInstance3D) -> Array[Material]:
	var out: Array[Material] = [node.material_override, node.material_overlay]
	var meshes: Array[Mesh] = []
	if node is MeshInstance3D:
		meshes.append((node as MeshInstance3D).mesh)
		for i in (node as MeshInstance3D).get_surface_override_material_count():
			out.append((node as MeshInstance3D).get_surface_override_material(i))
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh != null:
		meshes.append((node as MultiMeshInstance3D).multimesh.mesh)
	elif node is GPUParticles3D:
		for i in (node as GPUParticles3D).draw_passes:
			meshes.append((node as GPUParticles3D).get_draw_pass_mesh(i))
	elif node is CPUParticles3D:
		meshes.append((node as CPUParticles3D).mesh)
	for mesh in meshes:
		if mesh != null:
			for i in mesh.get_surface_count():
				out.append(mesh.surface_get_material(i))
	return out
