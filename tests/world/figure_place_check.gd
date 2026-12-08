extends "res://tests/check_case.gd"

## figure_place_check - a voiced cartoon's place made of props in its figures' look ([FigurePlace]), from made props (boxes),
## never the library's.
##
## - THE PLACE'S WORDS NAME ITS PROPS: a name whole or by its last word, in the plural too, one for each last word (CONTROL: words
##   naming none name nothing).
## - BIG THINGS IN A ROW BEHIND THE CAST, none overlapping, all on the set; SMALL THINGS ON THE TABLE-HIGH ONE, on its top and
##   within it (CONTROL: with no table-high thing, they stand on the floor beside the cast, clear of where it stands).
## - BUILT: its props as one inked mesh and its floor and wall as another, in the look asked for.
## - SEEN AS THE CAST IS DRAWN: the floor under the cast at [constant CartoonMotion.GROUND] of the picture's height, a body
##   [constant FigurePlace.TALL] tall [constant CartoonMotion.TALL] of it; a thing behind the cast seen higher than its feet.
##
##     godot --headless --path . --script tests/world/figure_place_check.gd


func _init() -> void:
	var names := ["a-mug", "heavy-sandstone-desk", "a-glass-spirit-lamp", "a-brass-hand-lens", "terracotta-hand-lantern",
		"a-tall-oak-cabinet"]
	var got := FigurePlace.matched("A cramped study: a heavy desk, two mugs, and a lamp by the cabinet.", names)
	got.sort()
	_ok(got == ["a-glass-spirit-lamp", "a-mug", "a-tall-oak-cabinet", "heavy-sandstone-desk"],
		"the place's words name its props, whole or by their last word, plural too (%s)" % [got])
	_ok(FigurePlace.matched("An empty field at dusk.", names).is_empty(), "CONTROL: words naming none name nothing")

	var wide := FigurePlace.TALL / CartoonMotion.TALL * (16.0 / 9.0)
	var sizes := {"desk": Vector3(150, 75, 70), "cabinet": Vector3(90, 180, 45), "mug": Vector3(10, 10, 8),
		"lamp": Vector3(12, 30, 12)}
	var at := FigurePlace.laid(sizes, wide, 4)
	var d: Vector3 = at["desk"]
	var c: Vector3 = at["cabinet"]
	_ok(d.z < -100.0 and c.z < -100.0 and is_zero_approx(d.y) and is_zero_approx(c.y)
		and (absf(d.x - c.x) >= (150.0 + 90.0) * 0.5) and absf(d.x) + 75.0 <= wide * 0.5 and absf(c.x) + 45.0 <= wide * 0.5,
		"big things in a row behind the cast, apart, on the set (desk %s, cabinet %s)" % [d, c])
	var on := true
	for n: String in ["mug", "lamp"]:
		var p: Vector3 = at[n]
		on = on and is_equal_approx(p.y, 75.0) and absf(p.x - d.x) + (sizes[n] as Vector3).x * 0.5 <= 75.0
	_ok(on, "small things stand on the table-high one, within it (mug %s, lamp %s)" % [at["mug"], at["lamp"]])
	var bare := FigurePlace.laid({"cabinet": sizes["cabinet"], "mug": sizes["mug"], "lamp": sizes["lamp"]}, wide, 4)
	_ok(is_zero_approx((bare["mug"] as Vector3).y) and absf((bare["mug"] as Vector3).x) > wide * CartoonMotion.ROW_MOST * 0.5
		and absf((bare["lamp"] as Vector3).x) > wide * CartoonMotion.ROW_MOST * 0.5,
		"CONTROL: with no table-high thing, they stand on the floor beside the cast (%s, %s)" % [bare["mug"], bare["lamp"]])

	var box := func(w: float, h: float, dp: float) -> Dictionary:
		return {"thing": {"name": "a box", "parts": [{"shape": "box", "size": [w, h, dp], "material": "oak"}]},
			"materials": {"oak": {"color": "#8a5a30"}}}
	var built := FigurePlace.build({"desk": box.call(150.0, 75.0, 70.0), "mug": box.call(10.0, 10.0, 8.0)}, "woodcut", "", 4,
		16.0 / 9.0)
	var scene: Node3D = built["root"]
	var meshes: Array = scene.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D)
	var mats: Array = meshes.map(func(m: MeshInstance3D) -> ShaderMaterial: return m.get_surface_override_material(0))
	_ok(meshes.size() == 2 and (mats[0] as ShaderMaterial).next_pass != null and (mats[1] as ShaderMaterial).next_pass == null
		and float((mats[0] as ShaderMaterial).get_shader_parameter("carve")) > 0.0 and (built["things"] as Array).size() == 2,
		"built: its props one inked mesh, its floor and wall another, in the look asked for")
	_place = FigurePlace.new(built, 1)
	_tex = _place.texture(root)


var _place: FigurePlace = null
var _tex: Texture2D = null
var _ran := false


# The camera read once its viewport is in the tree.
func _process(_delta: float) -> bool:
	if _ran:
		return false
	_ran = true
	var cam: Camera3D = null
	for n: Node in (_place.node.get_child(0) as Node).get_children():
		if n is Camera3D:
			cam = n
	var size := Vector2(FigurePlace.SIZE["live"])
	var feet := cam.unproject_position(Vector3.ZERO)
	var head := cam.unproject_position(Vector3(0.0, FigurePlace.TALL / 100.0, 0.0))
	var desk := cam.unproject_position(Vector3(0.0, 0.0, -FigurePlace.BACK / 100.0))
	_ok(_tex != null and absf(feet.y / size.y - CartoonMotion.GROUND) < 0.01
		and absf((feet.y - head.y) / size.y - CartoonMotion.TALL * cos(deg_to_rad(FigurePlace.TILT))) < 0.01,
		"seen as the cast is drawn: its feet at %.3f of the height, a body %.3f of it"
			% [feet.y / size.y, (feet.y - head.y) / size.y])
	_ok(desk.y < feet.y - 30.0, "a thing behind the cast is seen higher than its feet (%.0f over %.0f)" % [desk.y, feet.y])
	_place.free_node()
	quit(1 if _fails > 0 else 0)
	return false
