extends "res://tests/unit_ok_case.gd"

## world_look_unit - the look a 3D world is drawn in as it is set ([WorldLook]), and what its sheets are handed.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=world_look_unit`)
##
## - As made, a world's sheets are hidden and hold no material; the dials up, each holds its own. Control: the flare's dial
##   alone leaves the ink's sheet bare.
## - What is out of range, misspelled or no color is held to what each may be.
## - Only where there is hatching is the sheet that reads the shadows drawn.
## - The haze handed the ink is the world's fog, none where it has none.


func _initialize() -> void:
	print("world_look_unit")
	var root := Node3D.new()
	var env := Environment.new()
	WorldLook.choose({})
	WorldLook.hang(root, env)
	var ink := root.get_node("Ink") as InkSheet
	var flare := root.get_node("LensFlare") as LensFlare
	_ok(not ink.visible and ink.material_override == null and not flare.visible and flare.material_override == null,
		"as made nothing is hung over the frame")
	WorldLook.choose({"flare": 0.5})
	_ok(flare.visible and flare.material_override != null and not ink.visible, "the flare's dial up is the flare alone")
	WorldLook.choose({"contours": 0.5})
	_ok(ink.visible and (ink.material_override as ShaderMaterial).shader == InkSheet.LINES and not flare.visible,
		"contours alone read no shadows")
	WorldLook.choose({"hatching": 0.5})
	_ok((ink.material_override as ShaderMaterial).shader == InkSheet.HATCHED, "hatching is drawn by the sheet that is lit")
	WorldLook.choose({})
	_ok(not ink.visible and ink.material_override == null, "back at none it lets go of it")
	var held := WorldLook.sanitize({"contours": 7.0, "hatching": -1.0, "ink": "mud", "flare": "much", "noir": 1.0})
	_ok(held == {"contours": 1.0, "hatching": 0.0, "ink": WorldLook.MADE["ink"], "flare": 0.0,
		"bokeh": 0.0, "bokeh_from": WorldLook.MADE["bokeh_from"]},
		"what is said is held to what it may be (%s)" % held)
	_ok(WorldLook.sanitize({"ink": "#203040"})["ink"] == "#203040", "control: a color is kept")
	var through := Node3D.new()
	WorldLook.hang(through, env, false)
	_ok(through.has_node("Ink") and not through.has_node("LensFlare"), "a world seen through something has no lens of its own")
	_ok(InkSheet.haze_of(env).w == 0.0, "a world with no fog hides no line")
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 2.0
	env.fog_depth_end = 9.0
	env.fog_density = 0.9
	_ok(is_equal_approx(InkSheet.haze_of(env).y, 9.0) and is_equal_approx(InkSheet.haze_of(env).w, 0.9),
		"its fog thins the lines")
	root.free()
	through.free()
	WorldLook.choose({})
	print("world_look_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
