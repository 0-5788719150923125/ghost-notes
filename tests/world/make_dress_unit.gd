extends "res://tests/unit_ok_case.gd"

## make_dress_unit - a make dressed by what a note keeps of it ([MakeDress]): a lamp's light and a page's face.
##
## - A light goes with the color picked (CONTROL: with none picked, it is the make's own).
## - A face is printed with its picture, on its card, lit from behind as its row says (CONTROL: with no picture handed, nothing).
## - Copies are colored from the palette chosen; told to be all alike they take none, and draw as much all the same.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=make_dress_unit`)

const INK := {"form": "terminal_glass", "kept": "shade", "field": "text", "material": ""}
const MANY := {"form": "phones", "kept": "jars", "palettes": {"office": ["#102030"], "bright": ["#ff0000", "#00ff00"]}}


func _init() -> void:
	var picked := {"shade": {"text": "#ff2020"}}
	var lights: Array[Color] = []
	for makes: Dictionary in [{}, picked]:
		var rig := PropRig.new(PropMakes.made("lamp", {}, 1))
		MakeDress.tint(rig, INK, makes)
		lights.append((rig.lights()[0] as Light3D).light_color)
		rig.node.free()
	var plain := PropRig.new(PropMakes.made("lamp", {}, 1))
	_ok(lights[0].is_equal_approx((plain.lights()[0] as Light3D).light_color) and not lights[1].is_equal_approx(lights[0]),
		"a light goes with the color picked (CONTROL: none picked, its own)")
	plain.node.free()
	_ok(MakeDress.told({"form": "terminal_glass", "kept": "shade", "field": "text"}, picked) == "#ff2020"
		and MakeDress.ink("terminal_glass", "text", {}) == MakeDress.own_ink("terminal_glass", "text"),
			"a value is read as the note keeps it")
	var row: Dictionary = Schema.filled({"picture": "page", "lamp": "#ffcc88", "glow": 0.4}, MakeDress.PRINT)
	var tex := PlaceholderTexture2D.new()
	var m := MakeDress.printed(row, {"page": tex}, {})
	_ok(m.albedo_texture == tex and m.emission.is_equal_approx(Color("#ffcc88"))
		and is_equal_approx(m.emission_energy_multiplier, 0.4)
		and MakeDress.printed(row, {}, {}) == null,
			"a face is printed with its picture, lit from behind (CONTROL: with none, nothing)")
	var many: Dictionary = Schema.filled(MANY, MakeDress.MANY)
	var r := RandomNumberGenerator.new()
	var reds := {}
	for i in 40:
		reds[(MakeDress.colored(many, {"jars": {"palette": "bright"}}, r)["color"] as Color).to_html(false)] = true
	r.seed = 9
	var alike := MakeDress.colored(many, {"jars": {"colors": "own"}}, r)
	var after := r.randf()
	r.seed = 9
	MakeDress.colored(many, {}, r)
	_ok(reds.size() == 2 and reds.has("ff0000") and reds.has("00ff00") and alike.is_empty() and r.randf() == after,
		"copies are colored from their palette; alike, they take none and draw as much")
	print("make_dress_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
