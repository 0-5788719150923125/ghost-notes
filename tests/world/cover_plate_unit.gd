extends "res://tests/unit_case.gd"

## cover_plate_unit - a painted cover's plate ([CoverPlate]) and the book shown as the show has it ([BookProps]), with no tree:
##
## - a picture on a plain ground is laid whole inside its plate, its shape kept, the plate its ground; one painted to its edges
##   fills the plate one way and is framed a hair wider than itself; with no picture the plate is hidden (control);
## - a book's make says the words it is given on its faces for them ([method BookMake.worded]), its stand-ins gone and one given
##   none saying nothing, the make as written untouched (control);
## - laid on a built book ([method BookProps.lay_cover]), the plate lies on the make's `cover` face, facing as it faces, and
##   the title stands clear of it; a cover with no picture lays nothing (control).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=cover_plate_unit`)

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _init() -> void:
	print("cover_plate_unit")
	var img := Image.create(200, 300, false, Image.FORMAT_RGB8)
	img.fill(Color(0.9, 0.85, 0.7))
	var tex := ImageTexture.create_from_image(img)
	var plain := BoundBookPart.CoverPicture.new()
	plain.plain = true
	plain.ground = Color(0.9, 0.85, 0.7)
	plain.subject = Rect2(0.3, 0.2, 0.4, 0.6)
	var painted := BoundBookPart.CoverPicture.new()
	var size := Vector2(0.8, 0.76)
	var plate := CoverPlate.new()
	plate.lay(size, tex, plain, 0.84, 1.0, Vector2.ZERO, 0.0003)
	var pic := plate.picture_now()
	var under := plate.under_now()
	var ps: Vector2 = pic["size"]
	_ok(plate.visible and absf(ps.x / ps.y - 200.0 / 300.0) < 1e-3 and ps.x <= size.x + 1e-5 and ps.y <= size.y + 1e-5
		and (under["size"] as Vector2).is_equal_approx(size) and (under["color"] as Color).is_equal_approx(plain.ground)
		and (pic["at"] as Vector3).z > 0.0 and absf((pic["at"] as Vector3).x) < 1e-5,
		"a picture on a plain ground lies whole on its plate, the plate its ground (%s on %s)" % [ps, size])
	plate.lay(size, tex, painted, 0.84, 1.0, Vector2(1.0, 0.0), 0.0003)
	pic = plate.picture_now()
	under = plate.under_now()
	ps = pic["size"]
	_ok(absf(ps.y - size.y) < 1e-5 and absf((pic["at"] as Vector3).x - (size.x - ps.x) * 0.5) < 1e-5
		and (under["size"] as Vector2).x > ps.x and (under["size"] as Vector2).x < ps.x * 1.05
		and (under["color"] as Color).is_equal_approx(CoverPlate.FRAME),
		"one painted to its edges fills its plate one way, moved where it is asked, framed a hair wider (%s, frame %s)"
			% [ps, under["size"]])
	plate.lay(size, null, painted, 0.84, 1.0, Vector2.ZERO, 0.0003)
	_ok(not plate.visible, "control: with no picture the plate is hidden")
	plate.free()
	# a make saying its words
	var own := PropMakes.own_of("bound_book")
	var said := BookMake.worded(own["thing"], {"title": "Cut It Out", "author": "A. Writer"})
	var texts := {}
	for p in said["parts"]:
		if String((p as Dictionary).get("shape", "")) == "face":
			texts[String(p["name"])] = String((p as Dictionary).get("text", ""))
	var written := (own["thing"]["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("name", "")) == "title")
	_ok(texts.get("title") == "Cut It Out" and texts.get("author") == "A. Writer" and texts.get("subtitle") == ""
		and String(written[0]["text"]) == "Title",
		"a make says the words it is given, one given none nothing (control: the make as written keeps its stand-in): %s"
			% str(texts))
	# the plate on a built book
	var safe := Props.sanitize({"things": [said], "materials": own["materials"]}, ["#888888"])
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 3)
	var cover := {"title": "Cut It Out", "subtitle": "", "author": "A. Writer", "picture": null, "seen": plain, "most": 0.84,
		"margin": 0.06, "scale": 1.0, "shift": Vector2.ZERO}
	var before := (b["node"] as Node).get_child_count()
	BookProps.lay_cover(b, cover)
	_ok((b["node"] as Node).get_child_count() == before, "control: a cover with no picture lays nothing")
	cover["picture"] = tex
	BookProps.lay_cover(b, cover)
	var laid: CoverPlate = null
	for c in (b["node"] as Node).get_children():
		if c is CoverPlate:
			laid = c
	var rig := PropRig.new(b)
	var face := rig.face_xf("cover")
	var title := rig.say("title", "Cut It Out")
	_ok(laid != null and laid.visible and laid.transform.origin.distance_to(face.origin) < 0.001
		and laid.transform.basis.z.normalized().dot(face.basis.z.normalized()) > 0.999
		and (laid.under_now()["size"] as Vector2).x * laid.transform.basis.x.length() < rig.face_size("cover").x + 1e-4
		and (laid.under_now()["size"] as Vector2).x * laid.transform.basis.x.length() > rig.face_size("cover").x * 0.98,
		"laid on a built book, the plate lies on its cover face, as large as it")
	_ok(title != null and title.lift > FaceWords.LIFT and title.lift > laid.transform.basis.z.length() * (BoundBookPart.PLATE_LIFT
		+ BoundBookPart.PLATE_GAP), "and the title stands clear of it (%.5f)" % (title.lift if title != null else 0.0))
	(b["node"] as Node).free()
	print("cover_plate_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
