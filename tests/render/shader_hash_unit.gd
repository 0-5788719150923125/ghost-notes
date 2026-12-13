extends "res://tests/unit_ok_case.gd"

## shader_hash_unit - no shader draws a number by multiplying a sine up ([constant SINE]): each compile of a shader may round
## `sin` its own way, and that makes a last digit's rounding into another number, so what is placed by it moves between two
## drawings of one held picture. A shader draws its numbers in whole ones (shaders/whole_hash.gdshaderinc).
##
## Two-sided: the same search finds the hash in a line that has it, however it is spaced, and not in a wave.
##
##     a unit of tests/render/render_units_check.gd (`-- --only=shader_hash_unit`)

const FOLDER := "res://shaders/"
## A sine or cosine taken times a number of a thousand or more.
const SINE := "(?:sin|cos)\\s*\\((?:[^()]|\\((?:[^()]|\\([^()]*\\))*\\))*\\)\\s*\\*\\s*[0-9]{4,}"


func _init() -> void:
	var sine := RegEx.create_from_string(SINE)
	var found := PackedStringArray()
	var read := 0
	for file: String in DirAccess.get_files_at(FOLDER):
		if not file.get_extension() in ["gdshader", "gdshaderinc"]:
			continue
		read += 1
		var lines := FileAccess.get_file_as_string(FOLDER + file).split("\n")
		for i in lines.size():
			if sine.search(lines[i].get_slice("//", 0)) != null:
				found.append("%s:%d" % [file, i + 1])
	_ok(read > 20 and found.is_empty(), "none of %d shaders multiplies a sine into a number%s"
		% [read, "" if found.is_empty() else ": " + ", ".join(found)])
	_ok(sine.search("return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);") != null
		and sine.search("x = fract( sin( x*91.7 + seed*7.3 )*43758.5 );") != null
		and sine.search("y = 0.5 + 0.5 * sin(time * 1.3 + p) * 20.0;") == null, "the control: the hash is found, a wave is not")
	print("shader_hash_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
