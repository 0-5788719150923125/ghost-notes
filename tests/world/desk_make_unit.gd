extends "res://tests/unit_case.gd"

## desk_make_unit - the desk itself is one prop for every desk ([DeskMake]): the Dispatch desk's and a desk format's ([DeskLook]),
## with no tree:
##
## - a desk format's top, unset, is the desk its number draws: its fields ([method DeskMake.own_of]) build the same top again, on
##   60 desks (control: another desk's fields build another top);
## - the Dispatch desk's own top is the one it has always had ([method DeskMake.top_of] against its table as it was written);
## - a property set plays on a desk format: its top made of stone in a color of its own, an inlay laid in it, and nothing else on
##   the desk moved (control: the desk's own is wood);
## - the mat taken off is gone from the desk's layers (control: on, it lies there); it is pictured as the desk lays it, on a piece
##   of the desk (control: the piece bare has no mat);
## - a thing turned on its entry stands so in the scene (control: unset, it lies as the number lays it);
## - what the scene builds is what is listed ([method DeskLook.stood_of]): before its set stands the look's things, after it what
##   stood - nothing under an open book - the mat with them (control: the things the open book's stretch would have held are
##   listed before it stands);
## - a kept make plays the desk by its part named `top` ([method DeskMake.surface_of]): its working surface read where the part
##   stands (control: a make with no `top` has none, and cannot play the role), stood with that surface at the desk's face, the
##   drawn top taken out and the mat kept (control: a make that cannot play it leaves the drawn top), and the stretches things are
##   set in kept to it (control: one that misses it is left as it is).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=desk_make_unit`)

var _fails := 0


func _init() -> void:
	_own()
	_dispatch()
	_set_one()
	_mat()
	_listed()
	_turned()
	_kept_desk()
	print("desk_make_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## A desk format's unset desk, rebuilt from its own fields.
func _own() -> void:
	var same := 0
	var other := 0
	for seed in range(1, 61):
		var d := DeskLook._desk(seed, false)
		var size := Vector2(float(d["top"]["size"][0]), float(d["top"]["size"][1]))
		var again := DeskMake.top_of(DeskMake.values_of({}, DeskLook.desk_own(seed)), size, "none",
			(d["materials"] as Dictionary)[DeskMake.MATERIAL])
		same += int(_top(d["top"], d["materials"]) == _top(again["top"], again["materials"]))
		var wrong := DeskMake.top_of(DeskMake.values_of({}, DeskLook.desk_own(seed + 1000)), size)
		other += int(_top(d["top"], d["materials"]) == _top(wrong["top"], wrong["materials"]))
	_ok(same == 60 and other == 0, "a desk's own fields build its drawn top again on %d of 60 desks (control: another's on %d)"
		% [same, other])


## The Dispatch desk's own top, as it was written before it was the shared desk's.
func _dispatch() -> void:
	var w := 160.0
	var d := 75.0
	var v := DeskMake.values_of({})
	var c := Color.html(String(v["wood"]))
	var was := {"shape": "rect", "size": [w, d], "thickness": float(v["thick"]), "edge": String(v["edge"]),
		"material": "the desk",
		"boards": {"width": float(v["boards"]), "turn": 0.0}, "base": "none"}
	var mat := {"kind": "wood", "color": "#" + c.to_html(false), "color2": "#" + c.darkened(0.52).to_html(false),
		"polish": float(v["polish"]), "pattern": 0.6, "grain": float(v["grain"]), "wear": float(v["wear"])}
	var now := DeskMake.top_of(v, Vector2(w, d))
	_ok(_top(was, {"the desk": Props.sanitize_material(mat, "#2a1810")}) == _top(now["top"], now["materials"]),
		"the Dispatch desk's own top is the one it has always had")
	var stone := DeskMake.top_of(DeskMake.values_of({"made": "stone"}), Vector2(w, d))
	_ok(String((stone["materials"]["the desk"] as Dictionary)["kind"]) == "stone",
		"control: set to stone, the Dispatch desk's top is stone")


## A property set on a desk format's desk.
func _set_one() -> void:
	var seed := _seed_of("wood")
	var own := DeskLook.of(seed, {"things": ["mug", "pencil"]})
	var set := DeskLook.of(seed, {"things": ["mug", "pencil"], "top": {"made": "stone", "wood": "#7f8a92", "inlay": "checks"}})
	var m: Dictionary = (set["materials"] as Dictionary)[DeskMake.MATERIAL]
	var top: Dictionary = set["top"]
	_ok(String(m["kind"]) == "stone" and String(m["color"]).to_lower() == "#7f8a92"
		and String((top.get("pattern", {}) as Dictionary).get("kind", "")) == "checks" and top["size"] == own["top"]["size"]
		and str(set["things"]) == str(own["things"]),
		"a desk set to stone in a color of its own, checks inlaid, is that desk, nothing on it moved (%s)" % m["kind"])
	_ok(String(((own["materials"] as Dictionary)[DeskMake.MATERIAL] as Dictionary)["kind"]) == "wood",
		"control: the desk's own top is wood")


## The mat taken off and put on.
func _mat() -> void:
	var seed := 3128
	var on := DeskLook.of(seed, {"things": ["mug", "mat"]})
	var off := DeskLook.of(seed, {"things": ["mug"]})
	_ok((off["layers"] as Array).is_empty() and not ("mat" in DeskLook.kinds(off)),
		"the mat taken off lies nowhere on the desk")
	_ok((on["layers"] as Array).size() == 1 and "mat" in DeskLook.kinds(on), "control: put on, the mat lies under the pad")
	# ...and it can be pictured on its own: the mat the desk lays, lying on a piece of the desk (control: that piece bare)
	var layer := DeskLook.mat_layer(seed)
	var v := DeskMake.values_of({}, DeskLook.desk_own(seed))
	var with := DeskMake.mat_made(v, layer)
	var meshes := func(n: Node) -> int: return n.find_children("*", "MeshInstance3D", true, false).size()
	var t := DeskMake.top_of(v, Vector2(float(layer["size"][0]) + 8.0, float(layer["size"][1]) + 8.0), "none")
	var plain := Tables.build(Tables.sanitize(t["top"], [], t["materials"], []), 1)
	_ok(layer == (on["layers"] as Array)[0] and int(meshes.call(with["node"])) > int(meshes.call(plain["node"])),
		"the mat is pictured as the desk lays it, on a piece of the desk (control: the piece bare has no mat): %d / %d meshes"
			% [int(meshes.call(with["node"])), int(meshes.call(plain["node"]))])
	(with["node"] as Node).free()
	(plain["node"] as Node).free()



## A thing turned on its entry stands turned so in the scene: set on the rows, carried by the picks into the look, and laid by the
## desk at that turn (control: unset, the desk's number lays it otherwise).
func _turned() -> void:
	var seed := 3128
	var rows := DeskRows.new(func() -> int: return seed)
	rows.set_turn("mug", 90.0)
	var turned := DeskLook.dress(DeskLook.of(seed, DeskLook.picks_of(rows.picks())), seed, LegalPad.DESK_Y)
	var plain := DeskLook.dress(DeskLook.of(seed, DeskLook.picks_of({"things": rows.desk_things()})), seed, LegalPad.DESK_Y)
	var mug_of := func(d: Dictionary) -> float:
		for t in d["things"]:
			if String((t as Dictionary)["key"]) == "mug":
				return fposmod(((t as Dictionary)["made"]["node"] as Node3D).rotation.y, TAU)
		return -1.0
	var a: float = mug_of.call(turned)
	var b: float = mug_of.call(plain)
	_ok(rows.thing_turns() == {"mug": 90.0} and absf(a - deg_to_rad(90.0)) < 1e-4 and b >= 0.0 and absf(b - a) > 1e-3,
		"a mug turned 90 degrees on its entry stands so (%.3f rad), or unset lies there too (%.3f)" % [a, b])
	(turned["node"] as Node).free()
	(plain["node"] as Node).free()

## What is listed: the look's things before the set stands, what stood after.
func _listed() -> void:
	var seed := 3128
	var told := {"clear": [0.2452, 0.1958]}
	var look := DeskLook.of(seed, {}, told)
	var before := DeskLook.stood_of(look, seed)
	var got := DeskLook.generate({"look": look, "seed": seed}, told)
	var built: Array = (got["things"] as Array).map(func(t: Dictionary) -> String: return String(t["key"]))
	(got["root"] as Node).free()
	var after := DeskLook.stood_of(look, seed)
	var want: Array = []
	for k in DeskLook.THINGS:
		if k in built or (k == "mat" and not (look["layers"] as Array).is_empty()):
			want.append(k)
	_ok(after == want and "mat" in after, "once the set stands, what is listed is what it stood, the mat with it (%s)"
		% str(after))
	_ok(before.size() > after.size(), "control: before it stands, the things under the open book are listed too (%s)"
		% str(before))


## A kept make playing the desk: a top on four legs, its working surface its part named `top`.
func _kept_desk() -> void:
	var leg := func(x: float, z: float) -> Dictionary:
		return {"shape": "box", "size": [4.0, 72.0, 4.0], "at": [x, 0.0, z], "material": "wood"}
	var parts: Array = [leg.call(-50.0, -25.0), leg.call(50.0, -25.0), leg.call(-50.0, 25.0), leg.call(50.0, 25.0),
		{"name": "top", "shape": "box", "size": [120.0, 3.0, 70.0], "at": [0.0, 72.0, 0.0], "material": "wood"}]
	var thing := {"name": "a plain desk", "parts": parts}
	var mats := {"wood": {"kind": "wood", "color": "#5a3820"}}
	var bare := {"name": "a bench", "parts": parts.slice(0, 4)}
	_ok(PropMakes.fits(DeskMake.ROLE, thing) and not PropMakes.fits(DeskMake.ROLE, bare),
		"a make with a top plays the desk (control: one without cannot)")
	var safe := Props.sanitize({"things": [thing], "materials": mats}, ["#888888"])
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 1)
	var surf := DeskMake.surface_of(b)
	var rect: Rect2 = surf.get("rect", Rect2())
	_ok(not surf.is_empty() and absf(rect.size.x - 1.2) < 0.01 and absf(rect.size.y - 0.7) < 0.01
		and absf(float(surf["y"]) - 0.75) < 0.01, "its surface is its top's: %s at %.3f m" % [rect, float(surf.get("y", 0.0))])
	var safe_bare := Props.sanitize({"things": [bare], "materials": mats}, ["#888888"])
	var bb := Props.build((safe_bare["things"] as Array)[0], safe_bare["materials"], 1)
	_ok(DeskMake.surface_of(bb).is_empty(), "control: a make with no top has no surface")
	(bb["node"] as Node).free()
	# ...stood at the desk's face, its middle the top's, the drawn top taken out and the mat kept
	var look := DeskLook.of(_seed_of("wood"), {"things": ["mat"]})
	look["top"] = (look["top"] as Dictionary).duplicate()
	look["top"]["size"] = [120.0, 70.0]
	var spec := Tables.sanitize(look["top"], look["layers"], look["materials"], [])
	var face := -0.01
	var root := Node3D.new()
	var furniture: Node3D = Tables.build(spec, 1)["node"]
	root.add_child(furniture)
	var on := DeskLook._stood_desk(b, look, face, root, furniture)
	var node := root.get_node_or_null("DeskMake") as Node3D
	var top_y := float(surf["y"]) + (node.position.y if node != null else 0.0)
	var mid: Vector2 = (Tables.top_outline(look["top"])["center"] as Vector2) - Tables.ORIGIN
	_ok(node != null and absf(top_y - face) < 0.001 and absf(on.get_center().x - mid.x) < 0.001
		and absf(on.size.x - 1.2) < 0.01, "it stands with its surface at the desk's face (%.4f), over the top's middle (%s)"
		% [top_y, on])
	_ok(furniture.get_node_or_null("Top") == null and furniture.get_node_or_null("Layer 1") != null,
		"the drawn top is taken out, the mat kept")
	root.free()
	var root2 := Node3D.new()
	var furniture2: Node3D = Tables.build(spec, 1)["node"]
	root2.add_child(furniture2)
	var none := DeskLook._stood_desk({}, look, face, root2, furniture2)
	_ok(not none.has_area() and furniture2.get_node_or_null("Top") != null,
		"control: a make that cannot play the desk leaves the drawn top")
	root2.free()
	# ...and what things are set in kept to it
	var c := DeskLook.told_of({})
	var small := Rect2(-0.3, -0.2, 0.6, 0.4)
	var kept := DeskLook._on_surface(c, small)
	var reach: Rect2 = kept["reach"]
	_ok(small.encloses(reach) and not small.encloses(c["reach"]), "the reach is kept to the surface (%s)" % reach)
	var off := DeskLook._on_surface(c, Rect2(5.0, 5.0, 1.0, 1.0))
	_ok(off["reach"] == c["reach"], "control: a stretch that misses the surface is left as it is")


## A desk number whose own top is made of [param kind].
func _seed_of(kind: String) -> int:
	for seed in range(1, 200):
		if String(((DeskLook._desk(seed, false)["materials"] as Dictionary)[DeskMake.MATERIAL] as Dictionary)["kind"]) == kind:
			return seed
	return 1


## A top and its materials as they are built ([method Tables.sanitize]): what two tops are compared by.
func _top(top: Dictionary, materials: Dictionary) -> String:
	var t: Dictionary = top.duplicate(true)
	t.erase("base")
	var s := Tables.sanitize(t, [], materials, [])
	return str(s["top"])


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
