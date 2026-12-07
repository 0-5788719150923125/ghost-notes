extends RefCounted
class_name PropBuilds

## PropBuilds - each prop built once and handed out as copies: building a prop's meshes is most of what standing a set costs
## (a studio's ten designed things about four seconds; a copy of each a few milliseconds), so a set stood again copies.
##
## Use: [method built] with the key of everything the build reads ([method key_of]) and the build itself; what comes back is the
## caller's own, as [method Props.build]'s record is. [PropMakes.made] builds through it.
## Why: a copy, never the record held: a set owns its nodes and frees them. A copy finds every node its record names in the
## duplicate, and gives each material a node overrides a copy of its own (a light dimmed, a fur pressed, words on a face).
## Traps: a copy shares its meshes, so a part that rewrites its mesh in place rewrites every copy's. A held record is never in
## a tree, and at most [constant MOST] are held, the least recently used freed first. A copy is made on a worker, where
## anything asking an instance for its property list - `Node.duplicate()` on a geometry, `duplicate()` on a [ShaderMaterial] -
## waits on the rendering server until the app's thread next draws (a test's, forever): a node is made again from its class's
## stored properties ([method _clone]) and a shader material from the uniforms its code names ([method _material_copy]), its
## `#include`d files' among them (a liquid's are all in its include).
## Test: tests/world/prop_builds_unit.gd

## How many built props are held at most: a set's things, and the makes it had before a few changes.
const MOST := 32

static var _lock := Mutex.new()
static var _held := {}                        # key -> the record held (its node in no tree)
static var _order := PackedStringArray()      # the keys held, the least recently handed out first
static var _uniforms := {}                    # a shader's code -> the uniforms it names
static var _uniform_re: RegEx = null
static var _include_re: RegEx = null
static var _stored := {}                      # a class -> the properties it stores, as ClassDB lists them
## How many props were built here, as opposed to copied.
static var builds := 0


## The key of a build that reads [param inputs] (its thing and materials made safe, its seed, its fitting): equal inputs, one
## build.
static func key_of(inputs: Array) -> String:
	return var_to_str(inputs).sha256_text()


## The prop [param key] names: built by [param make] the first time (a [method Props.build] record), copied every time after,
## and the caller's own either way. A record with no node is handed back as it is and never held.
static func built(key: String, make: Callable) -> Dictionary:
	_lock.lock()
	if _held.has(key):
		var out := copied(_held[key] as Dictionary)
		_used(key)
		_lock.unlock()
		return out
	_lock.unlock()
	var b: Dictionary = make.call()
	_lock.lock()
	builds += 1
	# (two built at once: the one held first stays, and this one is its caller's)
	if not (b.get("node") is Node3D) or _held.has(key):
		_lock.unlock()
		return b
	_held[key] = b
	_used(key)
	while _order.size() > MOST:
		var gone: Dictionary = _held[_order[0]]
		_held.erase(_order[0])
		_order.remove_at(0)
		(gone["node"] as Node).free()
	var copy := copied(b)
	_lock.unlock()
	return copy


## Every record held let go (a test's own start).
static func clear() -> void:
	_lock.lock()
	for k: Variant in _held:
		((_held[k] as Dictionary)["node"] as Node).free()
	_held.clear()
	_order.clear()
	_lock.unlock()


## A copy of built record [param b] that is its own: its node duplicated, every node the record names (at any depth, as a value
## or a key) the duplicate's, every material a node overrides a copy of its own (one copy for what shared one), and its liquids
## drawn in the copy ([method PropLiquids.copy_into]). Touches no tree.
static func copied(b: Dictionary) -> Dictionary:
	var node: Node3D = b["node"]
	var dup := _clone(node) as Node3D
	var nodes := {node: dup}
	_pair(node, dup, nodes)
	var mats := {}
	for n: Variant in nodes.values():
		var g := n as GeometryInstance3D
		if g == null or g.material_override == null:
			continue
		if not mats.has(g.material_override):
			mats[g.material_override] = _material_copy(g.material_override)
		g.material_override = mats[g.material_override] as Material
	var out: Dictionary = _own(b, nodes, mats)
	var wet: Variant = b.get("liquids")
	if wet is PropLiquids and is_instance_valid(wet) and nodes.has(wet):
		out["liquids"] = (wet as PropLiquids).copy_into(nodes[wet] as PropLiquids,
			func(n: Node) -> Node: return nodes.get(n, n) as Node)
	return out


# --- inside ------------------------------------------------------------------------------------------------------------

## [param into] filled with each node under [param a] and the node standing in its place under [param b], its duplicate.
static func _pair(a: Node, b: Node, into: Dictionary) -> void:
	var n := mini(a.get_child_count(), b.get_child_count())
	for i in n:
		into[a.get_child(i)] = b.get_child(i)
		_pair(a.get_child(i), b.get_child(i), into)


## [param v] with every node in it the one [param nodes] pairs it with and every material the one [param mats] does, its
## dictionaries and arrays copied (their types kept); anything else as it is.
static func _own(v: Variant, nodes: Dictionary, mats: Dictionary) -> Variant:
	if v is Node:
		return nodes.get(v, v)
	if v is Material:
		return mats.get(v, v)
	if v is Dictionary:
		var src: Dictionary = v
		var d := src.duplicate()
		for k: Variant in src:
			var nk: Variant = _own(k, nodes, mats) if k is Object else k
			if not is_same(nk, k):
				d.erase(k)
			d[nk] = _own(src[k], nodes, mats)
		return d
	if v is Array:
		var a := (v as Array).duplicate()
		for i in a.size():
			a[i] = _own(a[i], nodes, mats)
		return a
	return v


## Node [param n] and everything under it made again: its class, name, groups and metadata, every property its class stores
## (as ClassDB lists them, never the instance - a geometry's own list asks the rendering server), its script and what the
## script stores, as `duplicate()` makes it.
static func _clone(n: Node) -> Node:
	var c := ClassDB.instantiate(n.get_class()) as Node
	for name: StringName in _stored_of(n.get_class()):
		c.set(name, n.get(name))
	var script := n.get_script() as Script
	if script != null:
		c.set_script(script)
		for p: Dictionary in script.get_script_property_list():
			if int(p["usage"]) & PROPERTY_USAGE_STORAGE:
				c.set(p["name"], n.get(p["name"]))
	if n is Node3D:
		(c as Node3D).transform = (n as Node3D).transform
	if not String(n.name).is_empty():
		c.name = n.name
	for m: StringName in n.get_meta_list():
		c.set_meta(m, n.get_meta(m))
	for g: StringName in n.get_groups():
		c.add_to_group(g, true)
	for child: Node in n.get_children():
		c.add_child(_clone(child))
	return c


## The properties class [param cls] stores, its script's own left out.
static func _stored_of(cls: StringName) -> Array:
	_lock.lock()
	if not _stored.has(cls):
		var names: Array = []
		for p: Dictionary in ClassDB.class_get_property_list(cls):
			if int(p["usage"]) & PROPERTY_USAGE_STORAGE and String(p["name"]) != "script":
				names.append(StringName(p["name"]))
		_stored[cls] = names
	var out: Array = _stored[cls]
	_lock.unlock()
	return out


## A copy of material [param m] that is its own, made without asking the rendering server: a [ShaderMaterial] by its shader,
## its order, its next pass, every uniform its shader's code names and its metadata (a brush's `tuft`, what the hands keep out
## of the fur by); any other by `duplicate()`.
static func _material_copy(m: Material) -> Material:
	var sm := m as ShaderMaterial
	if sm == null:
		return m.duplicate()
	var out := ShaderMaterial.new()
	out.shader = sm.shader
	out.render_priority = sm.render_priority
	out.next_pass = sm.next_pass
	if sm.shader != null:
		for u: String in _uniforms_of(sm.shader.code):
			var v: Variant = sm.get_shader_parameter(u)
			if v != null:
				out.set_shader_parameter(u, v)
	for k: StringName in sm.get_meta_list():
		out.set_meta(k, sm.get_meta(k))
	return out


## The uniforms shader code [param code] names (none of its global ones), its includes' with them, read from the code once.
static func _uniforms_of(code: String) -> PackedStringArray:
	_lock.lock()
	if _uniform_re == null:
		_uniform_re = RegEx.create_from_string("(?m)(?:^|[;{}\\s])(global\\s+|instance\\s+)?uniform\\s+(?:\\w+\\s+)*?(\\w+)\\s*(?:\\[[^\\]]*\\])?\\s*[:=;]")
	if not _uniforms.has(code):
		var names := PackedStringArray()
		for r: RegExMatch in _uniform_re.search_all(_included(code, 0)):
			if not r.get_string(1).begins_with("global") and not names.has(r.get_string(2)):
				names.append(r.get_string(2))
		_uniforms[code] = names
	var out: PackedStringArray = _uniforms[code]
	_lock.unlock()
	return out


## Shader code [param code] with each `#include` it names in its place, theirs too, [param depth] files down (a few at most).
## Called under the lock.
static func _included(code: String, depth: int) -> String:
	if _include_re == null:
		_include_re = RegEx.create_from_string("(?m)^\\s*#include\\s+\"([^\"]+)\"")
	if depth > 4 or not code.contains("#include"):
		return code
	var out := code
	for r: RegExMatch in _include_re.search_all(code):
		var path := r.get_string(1)
		var inc := FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
		if inc.is_empty():
			push_error("PropBuilds: shader include %s could not be read" % path)
		out = out.replace(r.get_string(0), _included(inc, depth + 1))
	return out


## The key a held record is under, handed out now: the last to be freed.
static func _used(key: String) -> void:
	var i := _order.find(key)
	if i >= 0:
		_order.remove_at(i)
	_order.append(key)
