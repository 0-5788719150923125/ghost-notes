extends "res://tests/unit_ok_case.gd"

## THE ROOMS BEHIND A BUILDING'S OWN WINDOWS ([Insides]): a row's `insides` is told to every material its copies are drawn by, a
## room's measures in the world's own meters; what is not a row's is said by its schema. Controls: a row with none leaves its
## materials as they are, and a width that is no number is said.


func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/prop.gdshader")
	Insides.tell([mat], {"key": "homes"})
	_ok(mat.get_shader_parameter("copy_insides") == null, "THE CONTROL: a row with no insides leaves its material as it is")
	Insides.tell([mat], {"insides": {"lit": 0.5, "bright": 2.0, "wide": 5.0, "high": 3.0, "deep": 6.0}})
	_ok((mat.get_shader_parameter("copy_insides") as Vector4).is_equal_approx(Vector4(0.5, 2.0, 0.0, 0.0)),
		"how many are lit, and how bright, are told, and that nobody is in them")
	_ok((mat.get_shader_parameter("copy_room") as Vector3).is_equal_approx(Vector3(0.05, 0.03, 0.06)),
		"a room's measures are told in the world's meters (%s)" % mat.get_shader_parameter("copy_room"))
	Insides.tell([mat], {"insides": {"people": 0.5, "style": "halls"}})
	_ok((mat.get_shader_parameter("copy_insides") as Vector4).z == 0.5 and (mat.get_shader_parameter("copy_insides") as Vector4).w
		== 1.0,
		"...but where it says so, and great halls where those are asked for")
	Insides.tell([mat], {"insides": {}})
	_ok((mat.get_shader_parameter("copy_insides") as Vector4).x > 0.0, "...and what is left out is as its schema says")
	Insides.tell([mat], {"insides": {"lit": 0.0}})
	_ok((mat.get_shader_parameter("copy_insides") as Vector4).x > 0.0, "a house with every lamp out still has its rooms")
	_ok(Schema.problems({"wide": 3.0}, Insides.SCHEMA, "insides").is_empty(), "a room said is right")
	_ok(not Schema.problems({"wide": "a hall"}, Insides.SCHEMA, "insides").is_empty(), "THE CONTROL: one of no number is said")
	quit(0 if _fails == 0 else 1)
