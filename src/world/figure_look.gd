extends RefCounted
class_name FigureLook

## FigureLook - the look a 3D figure is drawn in (data/figures/looks.json: plain, clean cel, woodcut, soft cel), set on every
## piece of a built figure and what it wears ([method apply]) so looks are set side by side in its view, and a figure keeps the
## one chosen as its `look`. A look is the flat-color shader's settings and its ink's; one that is `own` draws what is worn in its
## props' own materials.
##
## Test: tests/world/figure_wear_unit.gd (a look applied to a figure and what it wears).

const FILE := "res://data/figures/looks.json"
## The look a figure is drawn in where it names none: plain, the drawn looks (cel, woodcut) chosen on top.
const FIRST := "lit"

static var LOOKS: Dictionary = _looks()


## Every look's key, in its file's order.
static func keys() -> Array:
	return LOOKS.keys()


## Figure [param fig] ([method FigureBuild.build]) drawn in look [param key]: every piece's and wear's flat color and every ink.
## An unknown look is an error, and the first.
static func apply(fig: Dictionary, key: String) -> void:
	if not LOOKS.has(key):
		push_error("FigureLook: no look '%s'" % key)
		key = FIRST
	var row: Dictionary = LOOKS[key]
	var mat: Dictionary = row.get("material", {})
	var ink: Dictionary = row.get("ink", {})
	var todo: Array[Node] = [fig["node"] as Node]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		# (a worn thing in a look that draws things as they are: its prop's own materials, copied for it the first time; else
		# the figure's shader. Only on the app's thread: a build on a worker is drawn in the figure's shader until a look is set
		# where it is shown - the materials are shared by every build, and a worker copying them crashed beside another)
		if mi.has_meta(&"own_src") and mi.has_meta(&"cel") and OS.get_thread_caller_id() == OS.get_main_thread_id():
			if not mi.has_meta(&"own_mats"):
				mi.set_meta(&"own_mats", (mi.get_meta(&"own_src") as Array).map(func(o: Variant) -> Variant:
					return FigureWear.riding(o as Material)))
				FigureWear.draped(fig, String(mi.get_meta(&"drape_key", String(mi.name).trim_prefix(FigureWear.PREFIX))),
					mi.get_meta(&"own_mats"))
			var own: Array = mi.get_meta(&"own_mats")
			for s in mi.get_surface_override_material_count():
				var o: Material = own[s] if s < own.size() else null
				mi.set_surface_override_material(s, o if bool(row.get("own", false)) and o != null else mi.get_meta(&"cel"))
		var m := mi.get_meta(&"cel") as ShaderMaterial if mi.has_meta(&"cel") \
			else mi.get_surface_override_material(0) as ShaderMaterial
		if m == null:
			continue
		for k: Variant in mat:
			m.set_shader_parameter(String(k), float(mat[k]))
		var next := m.next_pass as ShaderMaterial
		if next != null:
			for k: Variant in ink:
				next.set_shader_parameter(String(k), float(ink[k]))
	fig["look"] = key


static func _looks() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not (got is Dictionary):
		push_error("FigureLook: %s does not read" % FILE)
		return {}
	return ((got as Dictionary).get("looks", {}) as Dictionary)
