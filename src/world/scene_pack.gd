extends RefCounted
class_name ScenePack

## ScenePack - what a worker built off the tree, as plain data a file can hold ([method bytes_to_var]), and made again from it:
## its nodes with their names, order and metadata, its meshes, MultiMeshes, pictures and materials, the script objects beside
## them, each told once and shared as it was. What is made again is the same thing to whatever reads it.
##
##   MadeOf.begin()                          # before anything is built; each maker of something large tells it
##   var p := ScenePack.of(built)            # on the worker that built it, before anyone else has it: quick, nothing is copied
##   if p.read_back(): write(p.data())       # on a worker, any time after
##   var again: Variant = ScenePack.made_of(data)      # null where the data is not whole
##
## A MESH'S OR A PICTURE'S NUMBERS ARE THE GRAPHICS CARD'S ONCE IT IS MADE, and reading one back holds a worker until the app's
## thread next draws: what a maker tells ([MadeOf]) is never read back, and what nobody told is read by [method read_back], one a
## frame, after the scene is shown.
##
## What it cannot tell ([member wrong] says what) is not kept at all: a callable, a script object of an inner class not among
## [constant INNER], a dictionary with an object for a key.
##
## Test: tests/world/city_stages_unit.gd.

## The key that marks a value standing for something plain data has no word for: an object's number, or a list of objects.
const MARK := "@"
const LIST := "@list"
## What is read back from a resource: its class -> the property that holds it.
const HEAVY := {"ArrayMesh": "_surfaces", "MultiMesh": "buffer", "ImageTexture": "image"}
## The inner classes it can tell: their outer script and their name there.
const INNER := [["res://src/world/distribution.gd", "Placed"], ["res://src/world/instanced_props.gd", "Copies"],
	["res://src/geometry/layouts.gd", "Points"],
	["res://src/world/line_net.gd", "Net"]]
## What is stored and not told (a light's intensity is only set where lights are measured as real ones are).
const NOT_TOLD := ["script", "resource_local_to_scene", "emission_intensity"]
## The metadata that says what a node's own copy of a shader is told ([method told_itself]).
const OWN := &"told_itself"
## The shortest buffer looked up among those told already.
const SHARED_LEAST := 64

## Why this cannot be kept, "" where it can.
var wrong := ""
var _root: Variant = null
var _things: Array[Dictionary] = []
var _ids := {}                                # an object's instance id -> its number
var _unread: Array = []                       # [what is told of it, the resource]
var _asks := true

static var _lock := Mutex.new()
static var _props := {}                       # a class -> [[name, default]]


## Node [param drawn]'s own copy of the shader it wears told [param value] for its instance uniform [param uniform], so that it is
## kept: the renderer alone has it, and asking it holds a worker until the next frame.
static func tell_itself(drawn: GeometryInstance3D, uniform: String, value: Variant) -> void:
	drawn.set_instance_shader_parameter(StringName(uniform), value)
	var all: Dictionary = drawn.get_meta(OWN, {})
	all[uniform] = value
	drawn.set_meta(OWN, all)


# --- telling it ------------------------------------------------------------------------------------

## [param v] and all it holds ([param told] false: nothing taken from what makers told, all of it to be read back).
static func of(v: Variant, told := true) -> ScenePack:
	var p := ScenePack.new()
	p._asks = told
	p._root = p._value(v)
	return p


## What nobody told read back, each a wait for the app's next frame: whether all of it is here. False too once the app quits.
func read_back() -> bool:
	for u: Array in _unread:
		if not wrong.is_empty() or Workers.quitting:
			return false
		var what: Resource = u[1]
		var name := String(HEAVY[what.get_class()])
		var v: Variant = what.get(name)
		if v is Image:
			v = _picture(v as Image)
		elif v is Array:
			for s: Dictionary in v:
				if s.has("material") or s.has("2d_material"):
					wrong = "a mesh with a material of its own"
		((u[0] as Dictionary)["p"] as Dictionary)[name] = v
	_unread.clear()
	return wrong.is_empty()


## How much is still to be read back ([method read_back]).
func unread() -> int:
	return _unread.size()


## All of it as plain data, each buffer told once however many use it. After [method read_back].
func data() -> Dictionary:
	var buffers: Array = []
	var by := {}
	for t in _things:
		var p: Variant = t.get("p")
		if not p is Dictionary or not (p as Dictionary).get("buffer") is PackedFloat32Array:
			continue
		var b: PackedFloat32Array = (p as Dictionary)["buffer"]
		if b.size() < SHARED_LEAST:
			continue
		var key := hash(b)
		var at := -1
		for i: int in by.get(key, []):
			if buffers[i] == b:
				at = i
		if at < 0:
			at = buffers.size()
			buffers.append(b)
			by[key] = (by.get(key, []) as Array) + [at]
		(p as Dictionary).erase("buffer")
		t["b"] = at
	return {"root": _root, "things": _things, "buffers": buffers}


func _value(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			return {MARK: _object(v as Object)} if v != null else null
		TYPE_ARRAY:
			var a: Array = v
			if a.get_typed_builtin() == TYPE_OBJECT:
				var s := a.get_typed_script() as Script
				if s != null and s.resource_path.is_empty():
					wrong = "a list of an inner class"
				return {LIST: a.map(_value), "class": String(a.get_typed_class_name()), "script": s.resource_path if s != null
					else ""}
			var out := a.duplicate()
			for i in out.size():
				if _holds(out[i]):
					out[i] = _value(out[i])
			return out
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if d.has(MARK) or d.has(LIST) or d.get_typed_value_builtin() == TYPE_OBJECT:
				wrong = "a dictionary of typed objects"
				return null
			var out := d.duplicate()
			for k: Variant in d:
				if k is Object or k is Array or k is Dictionary:
					wrong = "a dictionary keyed by more than a word or a number"
				if _holds(d[k]):
					out[k] = _value(d[k])
			return out
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			wrong = "a %s" % type_string(typeof(v))
			return null
	# (a packed array handed on is the one its owner goes on writing)
	return [v].duplicate(true)[0] if typeof(v) >= TYPE_PACKED_BYTE_ARRAY else v


static func _holds(v: Variant) -> bool:
	var t := typeof(v)
	return t >= TYPE_RID


func _object(o: Object) -> int:
	var id := o.get_instance_id()
	if _ids.has(id):
		return _ids[id]
	var at := _things.size()
	_ids[id] = at
	var t := {}
	_things.append(t)
	var res := o as Resource
	if res != null and res.resource_path.begins_with("res://") and not res.resource_path.contains("::"):
		t["path"] = res.resource_path
		return at
	if o is Image:
		t["class"] = "Image"
		t["image"] = _picture(o as Image)
		return at
	var cls := o.get_class()
	t["class"] = cls
	var props := {}
	t["p"] = props
	var script := o.get_script() as Script
	if script != null:
		if script.resource_path.is_empty() or script.resource_path.contains("::"):
			for row: Array in INNER:
				if _inner(row) == script:
					t["inner"] = row
			if not t.has("inner"):
				wrong = "an object of an inner class"
				return at
		else:
			t["script"] = script.resource_path
		for p: Dictionary in script.get_script_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				props[String(p["name"])] = _value(o.get(p["name"]))
	var heavy := String(HEAVY.get(cls, ""))
	for row: Array in _props_of(cls):
		var name: StringName = row[0]
		if name == heavy:
			_heavy(t, res, heavy)
			continue
		var v: Variant = o.get(name)
		if typeof(v) == typeof(row[1]) and v == row[1] or v == null:
			continue
		props[name] = _value(v)
	var mat := o as ShaderMaterial
	if mat != null and mat.shader != null:
		var worn := {}
		for u: String in PropBuilds._uniforms_of(mat.shader.code):
			var v: Variant = mat.get_shader_parameter(u)
			if v != null:
				worn[u] = _value(v)
		t["uniforms"] = worn
	for m: StringName in o.get_meta_list():
		var metas: Dictionary = t.get_or_add("meta", {})
		metas[m] = _value(o.get_meta(m))
	var node := o as Node
	if node != null:
		# (one nobody named is numbered by the engine again)
		t["name"] = String(node.name) if not String(node.name).begins_with("@") else ""
		# (those it was put in for good: a node put in one while it is in a tree is the tree's)
		for g: StringName in node.get_groups():
			if not String(g).begins_with("_"):
				(t.get_or_add("groups", []) as Array).append(g)
		if node.get_child_count() > 0:
			var under := PackedInt32Array()
			for child in node.get_children():
				under.append(_object(child))
			t["under"] = under
	return at


func _heavy(t: Dictionary, res: Resource, name: String) -> void:
	var told: Variant = MadeOf.of(res) if _asks else null
	var props: Dictionary = t["p"]
	# (kept in its place among the properties: a MultiMesh takes its buffer only once it knows how many it draws)
	props[name] = null
	if told == null:
		_unread.append([t, res])
	elif told is Image:
		props[name] = _picture(told as Image)
	elif told is Array and not (told as Array).is_empty() and (told as Array)[0] is int:
		props.erase(name)
		t["arrays"] = told
	else:
		props[name] = told


static func _inner(row: Array) -> GDScript:
	return (load(String(row[0])) as GDScript).get_script_constant_map().get(String(row[1])) as GDScript


static func _picture(i: Image) -> Dictionary:
	return {"size": i.get_size(), "mips": i.has_mipmaps(), "format": i.get_format(), "data": i.get_data()}


## The properties class [param cls] stores, each with its value where nothing was set. Found under the lock: the engine keeps the
## defaults it finds in one map it does not guard, and two threads asking at once crash it.
static func _props_of(cls: String) -> Array:
	_lock.lock()
	var out: Variant = _props.get(cls)
	if out is Array:
		_lock.unlock()
		return out
	var rows: Array = []
	for p: Dictionary in ClassDB.class_get_property_list(cls):
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and not String(p["name"]) in NOT_TOLD:
			rows.append([StringName(p["name"]), ClassDB.class_get_property_default_value(cls, p["name"])])
	_props[cls] = rows
	_lock.unlock()
	return rows


# --- making it again ---------------------------------------------------------------------------------

## What [param data] ([method data]; used up by it) tells, made again; null where a part of it cannot be. On any thread.
static func made_of(data: Dictionary) -> Variant:
	if not (data.get("things") is Array and data.get("buffers") is Array and data.has("root")):
		return null
	var things: Array = data["things"]
	var buffers: Array = data["buffers"]
	var out: Array[Object] = []
	for t: Dictionary in things:
		var o: Object = null
		if t.has("path"):
			o = load(String(t["path"])) as Resource
		elif t.has("image"):
			o = _pictured(t["image"])
		elif t.has("script") or t.has("inner"):
			var script := load(String(t["script"])) as GDScript if t.has("script") else _inner(t["inner"])
			o = script.new() as Object if script != null else null
		else:
			o = ClassDB.instantiate(String(t["class"]))
		if o == null:
			_freed(out)
			return null
		out.append(o)
	# (what others are drawn from first: meshes and pictures, then what holds them, the nodes last)
	var later: Array[int] = []
	var nodes: Array[int] = []
	for i in things.size():
		if out[i] is Mesh or out[i] is Texture2D or out[i] is Shader:
			_fill(out[i], things[i], out, buffers)
		elif out[i] is Node:
			nodes.append(i)
		else:
			later.append(i)
	later.reverse()
	for i in later:
		_fill(out[i], things[i], out, buffers)
	for i in nodes:
		_fill(out[i], things[i], out, buffers)
	return _again(data["root"], out)


static func _freed(out: Array[Object]) -> void:
	for o in out:
		if o is Node:
			o.free()


static func _fill(o: Object, t: Dictionary, out: Array[Object], buffers: Array) -> void:
	if not t.has("p"):
		return
	var props: Dictionary = t["p"]
	for k: Variant in props:
		var v: Variant = props[k]
		if k == "image" and o is ImageTexture:
			v = _pictured(v)
		elif typeof(v) >= TYPE_OBJECT:
			v = _again(v, out)
		o.set(StringName(k), v)
		if v != null and HEAVY.get(o.get_class(), "") == k:
			MadeOf.tell(o as Resource, v)
	if t.has("b"):
		(o as MultiMesh).buffer = buffers[int(t["b"])]
		MadeOf.tell(o as Resource, buffers[int(t["b"])])
	if t.has("arrays"):
		var a: Array = t["arrays"]
		(o as ArrayMesh).add_surface_from_arrays(int(a[0]), a[1], [], {}, int(a[2]))
		MadeOf.tell(o as Resource, a)
	for k: Variant in t.get("uniforms", {}):
		(o as ShaderMaterial).set_shader_parameter(StringName(k), _again(t["uniforms"][k], out))
	for k: Variant in t.get("meta", {}):
		o.set_meta(StringName(k), _again(t["meta"][k], out))
	var node := o as Node
	if node == null:
		return
	for k: Variant in node.get_meta(OWN, {}):
		(node as GeometryInstance3D).set_instance_shader_parameter(StringName(k), node.get_meta(OWN)[k])
	if not String(t["name"]).is_empty():
		node.name = String(t["name"])
	for g: StringName in t.get("groups", []):
		node.add_to_group(g, true)
	for i: int in t.get("under", PackedInt32Array()):
		node.add_child(out[i] as Node)


static func _pictured(d: Dictionary) -> Image:
	var size: Vector2i = d["size"]
	return Image.create_from_data(size.x, size.y, bool(d["mips"]), int(d["format"]) as Image.Format, d["data"])


static func _again(v: Variant, out: Array[Object]) -> Variant:
	if v is Array:
		var a: Array = v
		for i in a.size():
			if _holds(a[i]):
				a[i] = _again(a[i], out)
		return a
	if v is Dictionary:
		var d: Dictionary = v
		if d.has(MARK):
			return out[int(d[MARK])]
		if d.has(LIST):
			var script := load(String(d["script"])) as Script if not String(d["script"]).is_empty() else null
			return Array((d[LIST] as Array).map(_again.bind(out)), TYPE_OBJECT, StringName(d["class"]), script)
		for k: Variant in d:
			if _holds(d[k]):
				d[k] = _again(d[k], out)
		return d
	return v
