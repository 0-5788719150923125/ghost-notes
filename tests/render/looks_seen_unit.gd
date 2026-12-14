extends "res://tests/unit_ok_case.gd"

## looks_seen_unit - what a show was drawn with is remembered as looks, each told from the others, and made again the same
## ([LooksSeen]).
##
## - Two plain materials that differ only in a color are one look; one that is seen from both sides is another (CONTROL: the
##   switch left off, it is the first again). A shader written as the app runs is a look, one of the app's files is not.
## - A look made again from its file has the switches of the material it was read from, and a written shader is the very shader
##   the show takes ([method LooksSeen.shader_of]), so one readied is one the show does not load.
## - What is seen again writes nothing; what is new goes first; no more than [constant LooksSeen.MOST] are kept.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=looks_seen_unit`)

const KEPT := "user://looks_seen_test.json"
const CODE := "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(0.25); }\n"


func _init() -> void:
	LooksSeen.path = KEPT
	Files.remove(KEPT)
	var root := Node3D.new()
	var red := _thing(root)
	red.albedo_color = Color.RED
	var blue := _thing(root)
	blue.albedo_color = Color.BLUE
	_ok(LooksSeen.of(root).size() == 1, "CONTROL: two that differ in a color alone are one look")
	blue.cull_mode = BaseMaterial3D.CULL_DISABLED
	blue.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var looks := LooksSeen.of(root)
	_ok(looks.size() == 2, "one seen from both sides is another (%d looks)" % looks.size())

	var written := MeshInstance3D.new()
	var own := ShaderMaterial.new()
	own.shader = LooksSeen.shader_of(CODE)
	written.material_override = own
	root.add_child(written)
	var of_a_file := MeshInstance3D.new()
	var theirs := ShaderMaterial.new()
	theirs.shader = load("res://shaders/table_room.gdshader")
	of_a_file.material_override = theirs
	root.add_child(of_a_file)
	looks = LooksSeen.of(root)
	_ok(looks.size() == 3 and looks.any(func(l: Dictionary) -> bool: return l.get("code") == CODE),
		"a shader written as the app runs is a look, one of its files is not (%d looks)" % looks.size())

	LooksSeen.remember(looks)
	var read := LooksSeen.kept()
	var again: Array[Material] = []
	for look in read:
		again.append(LooksSeen.material(look))
	_ok(read.size() == 3 and again.any(_two_sided), "read back from its file, the two-sided one has its switches")
	_ok(again.any(func(m: Material) -> bool: return m is ShaderMaterial and is_same((m as ShaderMaterial).shader, own.shader)),
		"and the written one is the show's own shader")

	var was := FileAccess.get_file_as_string(KEPT)
	looks.reverse()
	LooksSeen.remember(looks)
	_ok(FileAccess.get_file_as_string(KEPT) == was, "what is seen again writes nothing")
	var many: Array[Dictionary] = []
	for i in LooksSeen.MOST + 5:
		many.append({"code": "// %d" % i})
	LooksSeen.remember(many)
	_ok(LooksSeen.kept().size() == LooksSeen.MOST and LooksSeen.kept()[0] == many[0],
		"what is new goes first, and no more than %d are kept" % LooksSeen.MOST)
	Files.remove(KEPT)
	LooksSeen.path = LooksSeen.PATH
	root.free()
	print("looks_seen_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _two_sided(m: Material) -> bool:
	var look := m as StandardMaterial3D
	return look != null and look.cull_mode == BaseMaterial3D.CULL_DISABLED \
		and look.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR


static func _thing(root: Node) -> StandardMaterial3D:
	var thing := MeshInstance3D.new()
	var look := StandardMaterial3D.new()
	thing.material_override = look
	root.add_child(thing)
	return look
