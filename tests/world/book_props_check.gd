extends Node

## book_props_check - the bound book's role on a note's Props card ([BookProps]), its make chosen there and kept among the Format
## card's rows ([PartRows], the bound book's `makes`), and the cover's words on the make's faces ([BoundBookPart]), on a library
## of the test's own:
##
##   tests/run_boot_probe.sh tests/world/book_props_check.gd 120
##
## - Every definition with a bound book offers its role (the novel's and the comic's clothbound book, the notebook's composition
##   book, the pop-up book's); the Format card hands the panel the section for a book, its one row the role's (control: a
##   definition with no bound book - the tablet - offers none, and its Format card hands none).
## - A kept make that fits is chosen from the card and kept in the block with its version; a version that lacks the cover's faces
##   keeps the old choice and says what it lacks; the Dex offers the role's own and the kept make that fits, never the one with no
##   faces (the control); "Its own" puts the role's own back and the block keeps nothing.
## - The playing book takes the choice as the note sets it: the kept make stands in place of its own, the cover's words on its
##   faces - its title face moved, the title moves with it (control: the role's own again puts the title back where it was).

const ROOT := "user://book_props_check"


## What a Format card is handed as the reading's panel: where it puts the sections it hands the Props card.
class FakePanel extends RefCounted:
	var prop_sections: Array = []
	var document_parts := {}


var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)
	else:
		print("  ok   " + what)


func _run() -> void:
	var was_library := Library.root
	_clean(ProjectSettings.globalize_path(ROOT))
	Library.root = ROOT.path_join("library")
	Library.discard = func(path: String) -> int: return DirAccess.remove_absolute(path)
	_offered()
	_card()
	_chosen()
	await _played()
	Library.root = was_library
	Library.discard = Callable()
	_clean(ProjectSettings.globalize_path(ROOT))
	print("book_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Which definitions offer the book's role.
func _offered() -> void:
	var roles := {}
	for k in ["book", "comic", "notebook", "popup", "tablet"]:
		roles[k] = BookProps.role_of(k)
	_ok(roles == {"book": "bound_book", "comic": "bound_book", "notebook": "composition_book", "popup": "bound_book",
		"tablet": ""}, "every definition with a bound book offers its role, the tablet none (%s)" % str(roles))
	_ok(BookProps.for_note({"format": "tablet"}) == null, "control: a definition with no bound book hands no section")


## The Format card hands the panel the book's section, and the tablet's hands none.
func _card() -> void:
	for k in ["book", "tablet"]:
		var panel := FakePanel.new()
		var card := FormatCard.new({"reading": true, "blocks": {"format": {"use": k}}, "workspace": panel})
		var books := panel.prop_sections.filter(func(s: Variant) -> bool: return s is BookProps)
		var rows: Array = (books[0] as BookProps).rows() if books.size() == 1 else []
		if k == "book":
			_ok(rows.size() == 1 and String((rows[0] as Dictionary)["key"]) == "role:bound_book"
				and String((rows[0] as Dictionary)["name"]) == "The bound book",
				"the novel's Format card hands the Props card the book's role, its one row (%s)" % str(rows.map(
					func(r: Dictionary) -> String: return String(r["key"]))))
		else:
			_ok(books.is_empty(), "control: the tablet's Format card hands the Props card no book (%d sections)"
				% panel.prop_sections.size())
		for s in books:
			(s as BookProps).settle()
		card.free()


## A make chosen from the card, refined, offered on the Dex and put back.
func _chosen() -> void:
	var rows := PartRows.for_note({"format": "book"})
	var sec := BookProps.for_note({"format": "book", "parts_rows": rows})
	var own := PropMakes.own_of("bound_book")
	var thing: Dictionary = (own["thing"] as Dictionary).duplicate(true)
	thing["name"] = "old book"
	_ok(ThingLibrary.keep(thing, own["materials"], "a book").is_empty(), "the book is kept")
	var faceless: Dictionary = thing.duplicate(true)
	faceless["name"] = "faceless book"
	faceless["parts"] = (faceless["parts"] as Array).filter(func(p: Variant) -> bool:
		return String((p as Dictionary).get("shape", "")) != "face")
	_ok(ThingLibrary.keep(faceless, own["materials"], "a book with no faces").is_empty(), "a book with no faces is kept")
	var name := String(ThingLibrary.read("old book").get("name", ""))
	var told := sec.refined("role:bound_book", name)
	var chosen := sec.make_of()
	var kept: Variant = ((rows.capture().get("parts", {}) as Dictionary).get("bound_book", {}) as Dictionary).get("makes", {})
	_ok(told.is_empty() and String(chosen.get("kept", "")) == name and not String(chosen.get("v", "")).is_empty()
		and kept == {"bound_book": chosen} and String((sec.rows()[0] as Dictionary)["name"]) == name,
		"a kept book that fits is chosen and kept in the block with its version (%s, %s)" % [told, str(kept)])
	var vi := ThingLibrary.add_version(name, faceless, own["materials"], "no faces", "the gate")
	ThingLibrary.use_version(name, vi)
	told = sec.refined("role:bound_book", name)
	_ok(told.contains("face title") and sec.make_of() == chosen,
		"a version with no cover faces keeps the old choice and says what it lacks (%s)" % told)
	ThingLibrary.use_version(name, 0)
	var shelf := sec.choices("role:bound_book")
	var keys: Array = (shelf.offers() if shelf != null else []).map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(keys.has("own") and keys.has("kept:" + name) and not keys.has("kept:faceless book"),
		"the Dex offers the role's own and the kept book that fits, never the one with no faces (%s)" % str(keys))
	_ok(sec.act("role:bound_book", "own").is_empty() and sec.make_of().is_empty() and rows.capture().is_empty(),
		"Its own puts the role's own back, and the block keeps nothing (%s)" % str(rows.capture()))
	sec.settle()
	rows.free()


## The playing book stands the make the note chooses, its cover's words on the make's faces.
func _played() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(160, 90)
	stage.own_world_3d = true
	add_child(stage)
	var f := Format.make("book")
	var feed := ShowFeed.new()
	f.feed = feed
	f.mount(stage)
	f.begin_session()
	var bb: Object = f.answerer("the_bound_book")
	var own_at: Vector3 = (bb.get("_cover_label") as Label3D).transform.origin
	var own := PropMakes.own_of("bound_book")
	var moved: Dictionary = (own["thing"] as Dictionary).duplicate(true)
	moved["name"] = "book titled low"
	for p in moved["parts"]:
		if String((p as Dictionary).get("name", "")) == "title":
			(p as Dictionary)["at"] = [-10.07, 0.0, 4.0]
	_ok(ThingLibrary.keep(moved, own["materials"], "a book with its title low").is_empty(), "the book titled low is kept")
	var choice := PropMakes.chosen({"kept": String(ThingLibrary.read("book titled low").get("name", ""))})
	var was_make: Node = bb.get("_make")
	f.take_note({"bound_book": {"makes": {"bound_book": choice}}})
	bb.call("_land_make")
	var at: Vector3 = (bb.get("_cover_label") as Label3D).transform.origin
	var faces: Dictionary = bb.get("_faces")
	var face_at: Vector3 = ((faces.get("title", {}) as Dictionary).get("xf", Transform3D.IDENTITY) as Transform3D).origin
	_ok(bb.get("_make") != was_make and absf(at.z - face_at.z) < 1e-4 and at.z - own_at.z > 0.3,
		"the kept make stands in place of its own, its title on its own title face (%s, the own's at %s)" % [at, own_at])
	f.take_note({})
	bb.call("_land_make")
	var back: Vector3 = (bb.get("_cover_label") as Label3D).transform.origin
	_ok(back.distance_to(own_at) < 1e-4, "control: the role's own again puts the title back (%s, was %s)" % [back, own_at])
	await get_tree().process_frame
	f.free()
	stage.free()
	feed.free()


func _clean(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		_clean(dir.path_join(sub))
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
	DirAccess.remove_absolute(dir)
