extends "res://tests/unit_case.gd"

## book_make_unit - a book is one make, written open and laid closed ([BookMake]), and the desk's books are that make in a stack
## ([method DeskLook.stacked]), with no tree:
##
## - the bound book's own make laid closed lies as one board's width and four layers high, its cover's faces up on top, reading
##   toward its far edge, its spine stood across its back edge (control: the make as written, open, is two boards wide and its
##   faces look down); thicker pages make it thicker by its blocks alone;
## - a stack lays each book closed on the one under it, each its own depth (a group's `scale`), cloth (its fabrics, a material of
##   its own) and words (on its faces, in the make's own lettering; none where it is given none, the make's stand-ins gone); a
##   book that names no cloth wears the make's; the composition book closes too, its words in black ink by hand on its label; no
##   more books than a thing's parts allow; a thing that is no book lays none (control);
## - the desk's books are the book's make: the bound book's parts and materials, laid closed, drawn the same for the same seed and
##   otherwise for another; a kept make plays them, worn as kept on the top book (control: the role's own wears none of it).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=book_make_unit`)

var _fails := 0


func _init() -> void:
	var own := PropMakes.own_of("bound_book")
	var thing: Dictionary = own["thing"]
	var mats: Dictionary = own["materials"]
	_closed(thing, mats)
	_stack(thing, mats)
	_desk(thing, mats)
	print("book_make_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## The bound book laid closed, against the make as written.
func _closed(thing: Dictionary, mats: Dictionary) -> void:
	var shut := _built(BookMake.closed(thing), mats)
	var open := _built(thing, mats)
	var sz: AABB = shut["size"]
	var oz: AABB = open["size"]
	_ok(BookMake.is_book(thing) and absf(sz.size.x - 0.2064) < 0.002 and absf(sz.size.y - 0.0226) < 0.0015
		and absf(sz.size.z - 0.304) < 0.002,
		"the bound book laid closed is one board wide with its spine, four layers high (%s)" % sz.size)
	_ok(oz.size.x > 0.39, "control: the make as written lies open, two boards wide (%.3f)" % oz.size.x)
	var title := _face(shut, sz)
	_ok(not title.is_empty() and (title["xf"] as Transform3D).basis.z.normalized().dot(Vector3.UP) > 0.999
		and (title["xf"] as Transform3D).basis.y.normalized().dot(Vector3.FORWARD) > 0.999
		and absf((title["xf"] as Transform3D).origin.y - sz.end.y) < 0.002,
		"closed, its title face looks up off its top and reads toward its far edge (%s)" % str(title.get("xf")))
	var otitle := _face(open, oz)
	_ok(not otitle.is_empty() and (otitle["xf"] as Transform3D).basis.z.normalized().dot(Vector3.DOWN) > 0.999,
		"control: open, its title face looks down")
	var spine := _spine(shut)
	_ok(spine.has_volume() and absf(spine.size.y - sz.size.y) < 0.002 and spine.position.x - sz.position.x < 0.001,
		"its spine stands across its back edge, as high as the book (%s)" % spine)
	var fat := _built(BookMake.closed(thing, 2.0), mats)
	_ok(absf((fat["size"] as AABB).size.y - sz.size.y - 0.0112) < 0.001,
		"pages twice as thick make it thicker by its blocks alone (%.4f against %.4f)" % [(fat["size"] as AABB).size.y,
			sz.size.y])
	for b in [shut, open, fat]:
		(b["node"] as Node).free()


## Three books in a stack, the composition book, the parts budget and a thing that is no book.
func _stack(thing: Dictionary, mats: Dictionary) -> void:
	var books := [{"long": 26.0, "pages": 1.0, "cloth": Color(0.6, 0.1, 0.1), "title": "Velomar", "author": "Rikadu"},
		{"long": 22.0, "pages": 1.5, "cloth": Color(0.1, 0.4, 0.2), "title": "Sotu", "author": "Bena", "turn": 8.0},
		{"long": 18.0, "pages": 0.8, "title": "Hapi", "author": "Zolo", "turn": -6.0}]
	var got := BookMake.stack(thing, mats, books)
	var st: Dictionary = got.get("thing", {})
	var sm: Dictionary = got.get("materials", {})
	var groups: Array = st.get("parts", [])
	var scales := groups.map(func(g: Dictionary) -> float: return float(g.get("scale", 1.0)))
	_ok(groups.size() == 6 and is_equal_approx(float(scales[0]), 26.0 / 30.4) and is_equal_approx(float(scales[4]), 18.0 / 30.4),
		"three books are three pairs of groups, each sized to its depth (%s)" % str(scales))
	_ok(sm.has("book cloth 1") and sm.has("book cloth 2") and not sm.has("book cloth 3")
		and String((sm["book cloth 1"] as Dictionary)["color"]) == "#" + Color(0.6, 0.1, 0.1).to_html(false)
		and sm.has("book cloth") and sm.has("page edges"),
		"each book's cloth is a material of its own, the one naming none the make's (%s)" % str(sm.keys()))
	var words := _words(st)
	_ok(words.has("Velomar") and words.has("Sotu") and words.has("Hapi") and words.has("Zolo")
		and String(words["Velomar"]) == "gilt" and not words.has("Title") and not words.has("Author"),
		"each book's words are on its faces, lettered as the make's are, its stand-ins gone (%s)" % str(words))
	var wordless := _words(BookMake.stack(thing, mats, [{}]).get("thing", {}))
	_ok(wordless.is_empty() and not _words({"parts": [{"parts": thing["parts"]}]}).is_empty(),
		"a book given no words says none (control: the make as written says its stand-ins): %s" % str(wordless))
	var built := _built(st, sm)
	var one := _built(BookMake.closed(thing), mats)
	var h1 := (one["size"] as AABB).size.y
	var want := h1 * 26.0 / 30.4 + (h1 + 0.0056) * 22.0 / 30.4 + (h1 - 0.00224) * 18.0 / 30.4
	_ok(absf((built["size"] as AABB).size.y - want) < 0.002 and absf((built["size"] as AABB).size.z - 0.27) < 0.02,
		"each lies on the one under it, its own thickness (%.4f, wanted %.4f)" % [(built["size"] as AABB).size.y, want])
	(built["node"] as Node).free()
	(one["node"] as Node).free()
	var comp := PropMakes.own_of("composition_book")
	var cw := _words(BookMake.stack(comp["thing"], comp["materials"], [{"title": "Notes", "author": "Me"}]).get("thing", {}))
	_ok(String(cw.get("Notes", "")) == "#1c1c1c", "the composition book closes, its words in black ink on its label")
	var many: Dictionary = thing.duplicate(true)
	for i in 8:
		(many["parts"] as Array).append({"shape": "box", "size": [1.0, 0.2, 1.0], "at": [12.0, 0.0, -10.0 + i],
			"material": "page edges"})
	var crowd: Array = (BookMake.stack(many, mats, [{}, {}, {}]).get("thing", {}) as Dictionary).get("parts", [])
	_ok(crowd.size() == 4, "a make of 21 parts stacks two books, within a thing's %d parts (%d groups)"
		% [Props.MAX_PARTS, crowd.size()])
	var bare := {"name": "a box", "parts": [{"shape": "box", "size": [5.0, 1.0, 5.0], "material": "m", "name": "block right"}]}
	_ok(BookMake.stack(bare, {}, [{}]).is_empty() and not BookMake.is_book(bare),
		"control: a thing with no boards is no book and lays none")


## The desk's books, its own and a kept make's.
func _desk(thing: Dictionary, mats: Dictionary) -> void:
	var a := _books(DeskLook.of(7, {"things": ["books"]}))
	var b := _books(DeskLook.of(7, {"things": ["books"]}))
	var c := _books(DeskLook.of(8, {"things": ["books"]}))
	var am: Dictionary = a.get("materials", {})
	_ok(not a.is_empty() and am.has("page edges") and am.keys().any(func(k: String) -> bool: return k.begins_with("book cloth"))
		and _shaped((a["thing"] as Dictionary)["parts"]) % _shaped(thing["parts"]) == 0,
		"the desk's books are the bound book's make, its parts and materials (%s)" % str(am.keys()))
	_ok(str(a) == str(b) and str(a) != str(c), "the same desk lays the same books, another desk others")
	var kept: Dictionary = mats.duplicate(true)
	kept["book cloth"] = (kept["book cloth"] as Dictionary).merged({"color": "#1d7a3a", "texture": "pitted"}, true)
	var mine := DeskLook.stacked("books", thing, kept, 7, true)
	var theirs := DeskLook.stacked("books", thing, mats, 7, false)
	var mm: Dictionary = mine["materials"]
	var worn := true
	for k in mm:
		if String(k).begins_with("book cloth") and String((mm[k] as Dictionary).get("texture", "")) != "pitted":
			worn = false
	_ok(String((mm["book cloth"] as Dictionary)["color"]) == "#1d7a3a" and _uses(mine["things"][0], "book cloth") and worn,
		"a kept make plays the desk's books: worn as kept on the top book, its texture on every book (%s)" % str(mm.keys()))
	_ok(not _uses(theirs["things"][0], "book cloth"),
		"control: the role's own make dresses every book in a cloth of its own")


## [param thing] (as written) built, as the desk builds it.
func _built(thing: Dictionary, mats: Dictionary) -> Dictionary:
	var safe := Props.sanitize({"things": [thing], "materials": mats}, ["#888888"])
	return Props.build((safe["things"] as Array)[0], safe["materials"], 1)


## Built thing [param b]'s first face whose words are a title, where it lies in it: `{xf}`, {} for none.
func _face(b: Dictionary, size: AABB) -> Dictionary:
	var root: Node3D = b["node"]
	for f in b.get("faces", []):
		var part: Dictionary = (f as Dictionary).get("part", {})
		var sz: Vector2 = part.get("size", Vector2.ZERO)
		if sz.x > 15.5 and sz.y > 5.0:
			return {"xf": BoundBookPart._chain((f as Dictionary)["node"], root)}
	return {}


## Where built thing [param b]'s spine lies: its meshes of a box standing upright, thinner than a centimeter.
func _spine(b: Dictionary) -> AABB:
	var root: Node3D = b["node"]
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var box := BoundBookPart._chain(mi, root) * (mi as MeshInstance3D).get_aabb()
		if box.size.x < 0.01 and box.size.y > 0.015:
			return box
	return AABB()


## The words on [param thing]'s faces (as written), each with its ink.
func _words(thing: Dictionary) -> Dictionary:
	var out := {}
	for g in thing.get("parts", []):
		for p in (g as Dictionary).get("parts", []):
			if (p as Dictionary).has("text"):
				out[String(p["text"])] = String(p.get("foil", p.get("ink", "")))
	return out


## The desk's books in [param look]: `{thing, materials}`.
func _books(look: Dictionary) -> Dictionary:
	for t in look.get("things", []):
		if String((t as Dictionary)["kind"]) == "books":
			return {"thing": t["thing"], "materials": t["materials"]}
	return {}


## How many shaped parts [param parts] (made safe) and their groups hold.
func _shaped(parts: Array) -> int:
	var n := 0
	for p in parts:
		n += _shaped((p as Dictionary)["parts"]) if (p as Dictionary).has("parts") else 1
	return n


## Whether a part of [param thing] (as written) or its groups is of material [param m].
func _uses(thing: Dictionary, m: String) -> bool:
	for p in thing.get("parts", []):
		if String((p as Dictionary).get("material", "")) == m or ((p as Dictionary).get("parts") is Array
				and _uses(p, m)):
			return true
	return false


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
