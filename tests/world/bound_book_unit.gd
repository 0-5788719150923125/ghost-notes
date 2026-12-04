extends "res://tests/unit_case.gd"

## bound_book_unit - the bound book is a prop in a role stood in the book's frame ([method BoundBookPart.place]), with no format
## mounted:
##
## - each role's own make (`bound_book`, `composition_book`) plays its role, and is stood with its back board [constant
##   BoundBookPart.CASE_W] wide, its top at [constant BoundBookPart.FLOOR_Y], its left edge the spine; every mesh of its front
##   board folds with the pivot and none of its back board's does; each page block is made a [constant BoundBookPart.BLOCK]
##   round its stack's origin; the composition book has a `label` under its front board, the clothbound book none (control: a
##   make whose front board is moved right of the spine folds none of it); each has a `title` and an `author` face, folding with
##   the front board, facing down off its outside, reading toward its far edge and lying where the cover's words are set (control:
##   the make with its faces taken off lacks them and cannot play its role);
## - a make with no back board is no book: {} (control: the shipped make is stood).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=bound_book_unit`)

var _fails := 0


func _init() -> void:
	for role in ["bound_book", "composition_book"]:
		var b := PropMakes.made(role, {}, 1)
		var g := BoundBookPart.place(b)
		var root: Node3D = b.get("node")
		var named := _named(b)
		var back := (g["frame"] as Transform3D) * BoundBookPart._box_of(named["back board"], root) if not g.is_empty() \
			else AABB()
		_ok(PropMakes.fits(role, PropMakes.own_of(role)["thing"]) and not g.is_empty()
			and is_equal_approx(back.size.x, BoundBookPart.CASE_W) and absf(back.end.y - BoundBookPart.FLOOR_Y) < 1e-5
			and absf(back.position.x) < 1e-5 and absf(back.get_center().z) < 1e-5,
			"%s's own make plays its role, its back board %.4f wide, its top at %.4f, its left edge at x = %.5f"
				% [role, back.size.x, back.end.y, back.position.x])
		var folded := {}
		for f in g.get("fold", []):
			folded[f[0]] = (f[1] as Transform3D) * (f[0] as MeshInstance3D).get_aabb()
		var front: Array = (named["front board"] as Node).find_children("*", "MeshInstance3D", true, false)
		var backs: Array = (named["back board"] as Node).find_children("*", "MeshInstance3D", true, false)
		_ok(not front.is_empty() and front.all(func(m: Node) -> bool: return folded.has(m) and (folded[m] as AABB).end.x < 1e-4)
			and not backs.any(func(m: Node) -> bool: return folded.has(m)),
			"%s's front board folds with the pivot, its back board stays (%d meshes fold)" % [role, folded.size()])
		var blocks: Dictionary = g.get("blocks", {})
		var made_ok := blocks.size() == 2
		for k in blocks:
			var n: Node3D = blocks[k][0]
			var box := (blocks[k][1] as Transform3D) * BoundBookPart._box_of(n, n)
			made_ok = made_ok and box.get_center().length() < 1e-4 and (box.size - BoundBookPart.BLOCK).length() < 1e-4
		_ok(made_ok, "%s's page blocks are each a block of the book's own size round its stack's origin" % role)
		var label: AABB = g.get("label", AABB())
		var fb: AABB = g.get("front", AABB())
		_ok((label.has_volume() and label.get_center().x < 0.0 and label.position.y < fb.position.y)
			== (role == "composition_book"),
			"%s %s" % [role, "has its label under its front board" if label.has_volume() else "has no label"])
		_faces(role, g, folded, fb, label)
		root.free()
	for role in ["bound_book", "composition_book"]:
		var bare: Dictionary = (PropMakes.own_of(role)["thing"] as Dictionary).duplicate(true)
		bare["parts"] = (bare["parts"] as Array).filter(func(p: Variant) -> bool:
			return String((p as Dictionary).get("shape", "")) != "face")
		var lacks := PropMakes.missing(role, bare)
		_ok(lacks.has("face title") and lacks.has("face author"),
			"the control: %s's make with its faces taken off cannot play the role (it lacks %s)" % [role, ", ".join(lacks)])
	var sp := PropMakes.spec("bound_book", {}, 1)
	var moved: Dictionary = (sp["thing"] as Dictionary).duplicate(true)
	for p in moved["parts"]:
		if String((p as Dictionary).get("name", "")) == "front board":
			(p as Dictionary)["at"] = [35.0, 0.0, 0.0]
	var safe := Props.sanitize({"things": [moved], "materials": sp["materials"]}, ["#888888"])
	var mb := Props.build((safe["things"] as Array)[0], safe["materials"], 1)
	var mg := BoundBookPart.place(mb)
	var mfront: Array = (_named(mb)["front board"] as Node).find_children("*", "MeshInstance3D", true, false)
	_ok(not mg.is_empty() and not mfront.is_empty() and (mg["fold"] as Array).all(func(f: Array) -> bool:
		return not mfront.has(f[0])), "the control: a front board right of the spine folds none of it")
	(mb["node"] as Node).free()
	var bare := Props.sanitize({"things": [{"name": "a block", "parts": [{"shape": "box", "size": [5.0, 1.0, 5.0],
		"material": "m", "name": "block right"}]}], "materials": {"m": {"color": "#808080"}}}, ["#888888"])
	var none := Props.build((bare["things"] as Array)[0], bare["materials"], 1)
	_ok(BoundBookPart.place(none).is_empty(), "a make with no back board is no book (control: the shipped makes were stood)")
	(none["node"] as Node).free()
	print("bound_book_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## Role [param role]'s make as [param g] places it: a `title` and an `author` face, each folding with the front board, facing down
## off its outside and reading toward its far edge, where the cover's words are set - on the clothbound book's board, the title
## 0.505 above its middle and the author 0.647 below; on the composition book's label, 0.05 above its middle and 0.1 below.
func _faces(role: String, g: Dictionary, folded: Dictionary, fb: AABB, label: AABB) -> void:
	var faces: Dictionary = g.get("faces", {})
	var on := label if label.has_volume() else fb
	var mid := on.get_center()
	var offs := {"title": -0.05, "author": 0.1} if label.has_volume() else {"title": -0.505, "author": 0.647}
	for nm in ["title", "author"]:
		var f: Dictionary = faces.get(nm, {})
		var xf: Transform3D = f.get("xf", Transform3D.IDENTITY)
		var want := Vector3(mid.x, on.position.y, mid.z + float(offs[nm]))
		_ok(not f.is_empty() and folded.has(f["node"]) and xf.basis.z.normalized().dot(Vector3.DOWN) > 0.999
			and xf.basis.y.normalized().dot(Vector3.FORWARD) > 0.999 and xf.origin.distance_to(want) < 0.004
			and (f["size"] as Vector2).x > 0.4,
			"%s's %s face folds with its front board, faces down off it and lies where its words are set (%s, wanted %s)"
				% [role, nm, xf.origin, want])


## Built make [param b]'s named parts: name -> its node.
func _named(b: Dictionary) -> Dictionary:
	var out := {}
	for w in b.get("works", []):
		var nm := String(((w as Dictionary).get("work", {}) as Dictionary).get("name", ""))
		if not nm.is_empty() and not out.has(nm):
			out[nm] = w["node"]
	return out


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
