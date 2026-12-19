extends RefCounted

## city_lines - a city ([method DistributedPart.built]) written out, a line a node and one for each other thing it holds: every
## property a node or a resource stores, every array of every mesh as the server has it, every buffer and picture, each as a hash
## where it is long. Two cities are the same where their lines are. What [param WITHOUT] names is how one was built, not what it
## is.

const WITHOUT := ["keeps", "graph", "root", "through"]
const NOT_TOLD := ["script", "resource_path", "resource_scene_unique_id", "resource_local_to_scene"]

var _lines := PackedStringArray()
var _seen := {}                      # an object's instance id -> how it is written


static func of(city: Dictionary) -> PackedStringArray:
	var me := new()
	var keys := city.keys()
	keys.sort()
	for k: String in keys:
		if not WITHOUT.has(k):
			me._lines.append("%s = %s" % [k, me._value(city[k])])
	me._node(city["root"], "root")
	if city.has("through"):
		me._lines.append("through")
		me._lines.append_array(of(city["through"]))
	return me._lines


## The first few lines that differ between [param a] and [param b]; none where they are the same.
static func differ(a: PackedStringArray, b: PackedStringArray, most := 4) -> PackedStringArray:
	var out := PackedStringArray()
	if a.size() != b.size():
		out.append("%d lines against %d" % [a.size(), b.size()])
	for i in mini(a.size(), b.size()):
		if a[i] != b[i] and out.size() < most:
			var at := 0
			while at < mini(a[i].length(), b[i].length()) and a[i][at] == b[i][at]:
				at += 1
			out.append("%s ...%s | %s" % [a[i].left(50), a[i].substr(maxi(at - 60, 0), 130), b[i].substr(maxi(at - 60, 0), 130)])
	return out


static func _short(v: Variant) -> String:
	return KeptStages.sum(var_to_bytes(v)).hex_encode().left(16)


func _value(v: Variant) -> String:
	if v == null:
		return "null"
	if v is Node:
		return "node " + _called(v as Node)
	if v is Object:
		var o: Object = v
		if not _seen.has(o.get_instance_id()):
			_seen[o.get_instance_id()] = "itself"
			_seen[o.get_instance_id()] = _object(o)
		return _seen[o.get_instance_id()]
	if v is Dictionary:
		var out := PackedStringArray()
		for k: Variant in (v as Dictionary):
			out.append("%s: %s" % [k, _value(v[k])])
		return "{%s}" % ", ".join(out)
	if v is Array:
		var out := PackedStringArray()
		for x: Variant in (v as Array):
			out.append(_value(x))
		return "[%s]" % ", ".join(out)
	return _short(v) if typeof(v) >= TYPE_PACKED_BYTE_ARRAY else var_to_str(v)


func _object(o: Object) -> String:
	if o is Resource and not (o as Resource).resource_path.is_empty() and not (o as Resource).resource_path.contains("::"):
		return (o as Resource).resource_path
	if o is ArrayMesh:
		var mesh := o as ArrayMesh
		var out := "mesh"
		for s in mesh.get_surface_count():
			for a: Variant in mesh.surface_get_arrays(s):
				out += " " + ("-" if a == null else _short(a))
			out += " further off " + _short(((mesh.get("_surfaces") as Array)[s] as Dictionary).get("lods"))
		return out
	if o is MultiMesh:
		var mm := o as MultiMesh
		return "%d copies %s colors %s of (%s)" % [mm.instance_count, _short(mm.buffer), mm.use_colors, _value(mm.mesh)]
	if o is Texture2D:
		return "picture " + _value((o as Texture2D).get_image())
	if o is Image:
		return "image %s %d %s" % [(o as Image).get_size(), (o as Image).get_format(), _short((o as Image).get_data())]
	var told := PackedStringArray()
	for p: Dictionary in o.get_property_list():
		var use := int(p["usage"])
		if (use & PROPERTY_USAGE_STORAGE or use & PROPERTY_USAGE_SCRIPT_VARIABLE) and not NOT_TOLD.has(p["name"]):
			told.append("%s=%s" % [p["name"], _value(o.get(p["name"]))])
	var all := " ".join(told)
	return "%s(%s)" % [o.get_class(), all if all.length() < 3000 else _short(all)]


# (a node nobody named is numbered by the engine, one after another)
static func _called(n: Node) -> String:
	return String(n.name) if not String(n.name).begins_with("@") else "unnamed"


func _node(n: Node, at: String) -> void:
	var told := PackedStringArray()
	for p: Dictionary in n.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_STORAGE and not NOT_TOLD.has(p["name"]):
			told.append("%s=%s" % [p["name"], _value(n.get(p["name"]))])
	for g in n.get_groups():
		told.append("in %s" % g)
	_lines.append("%s %s %s %s" % [at, n.get_class(), _called(n), " ".join(told)])
	for i in n.get_child_count():
		_node(n.get_child(i), "%s/%d" % [at, i])
