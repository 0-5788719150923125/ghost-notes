extends "res://tests/unit_ok_case.gd"

## Leaves as a mass (src/geometry/crown.gd): a unit of tests/geometry/geometry_units_check.gd (`-- --only=crown_unit`)
##
## - every form stands on its ground, fills near its size and no more than its raggedness past it, and is mostly sprays, each
##   tagged apart from its core; every normal is a unit, most facing out.
## - a fir's sprays are told as needles and no other form's are, and the shader that cuts leaves out of them (foliage.gdshaderinc)
##   has the crown's own numbers for that and for a sheet's width.
## - one seed is one crown. Control: another seed is another.


func _init() -> void:
	for form: String in Crown.FORMS:
		var size := Vector3(0.08, 0.1, 0.07)
		var c := _made(form, size, 5)
		var box := AABB(c.verts[0], Vector3.ZERO)
		var out := 0
		var long := 0
		var sprays := 0
		for i in c.verts.size():
			box = box.expand(c.verts[i])
			var from := c.verts[i] - Vector3(0.0, size.y * (0.0 if form == "mat" else 0.4), 0.0)
			out += 1 if c.normals[i].dot(Vector3(from.x, maxf(from.y, 0.0), from.z)) > 0.0 else 0
			long += 1 if absf(c.normals[i].length() - 1.0) > 0.01 else 0
			sprays += 1 if c.uv[i].x >= Crown.SPRAY else 0
		_ok(box.size.x > size.x * 0.7 and box.size.x < size.x * 1.7 and box.size.y > size.y * 0.6 and box.size.y < size.y * 1.7,
			"%s: fills its size (%.3f x %.3f for %.3f x %.3f)" % [form, box.size.x, box.size.y, size.x, size.y])
		_ok(long == 0 and out > c.verts.size() * 0.8, "%s: its normals face out (%d of %d)" % [form, out, c.verts.size()])
		_ok(sprays == 300 * 6 and c.verts.size() - sprays < 600, "%s: %d points of sprays, %d of core" % [form, sprays,
			c.verts.size() - sprays])
		var needles := 0
		for t in c.uv:
			needles += 1 if t.x >= Crown.NEEDLES else 0
		_ok(needles == (sprays if form == "cone" else 0), "%s: %d points of needles" % [form, needles])
		_ok(c.uv.size() == c.verts.size() and c.uv2.size() == c.verts.size(), "%s: every point told" % form)
	var shader := FileAccess.get_file_as_string("res://shaders/foliage.gdshaderinc")
	_ok(shader.contains("const float NEEDLES = %.1f;" % Crown.NEEDLES)
		and shader.contains("const float SHEET_ACROSS = %.2f;" % Crown.SHEET_ACROSS),
			"the shader lays leaves by the same numbers")
	_ok(_made("round", Vector3.ONE * 0.1, 5).verts == _made("round", Vector3.ONE * 0.1, 5).verts, "one seed is one crown")
	_ok(_made("round", Vector3.ONE * 0.1, 5).verts != _made("round", Vector3.ONE * 0.1, 6).verts,
		"the control: another is another")
	print("crown_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _made(form: String, size: Vector3, seed: int) -> Crown:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	return Crown.of(form, size, 300, 0.01, 0.4, rng)
