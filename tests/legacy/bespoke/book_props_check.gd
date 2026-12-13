extends Node

## book_props_check - the bound book's role on a note's Props card ([BoundBookProps]), its make chosen there and kept among the
## Format card's rows ([PartRows], the bound book's `makes`), and the cover's words on the make's faces ([BoundBookPart]), on a
## library of the test's own:
##
##   tests/run_boot_probe.sh tests/legacy/bespoke/book_props_check.gd 120
##
## - Every definition with a bound book offers its role (the novel's and the comic's clothbound book, the notebook's composition
##   book, the pop-up book's); the Format card hands the panel the section for a book, its one row the role's (control: a
##   definition with no bound book - the tablet - offers none, and its Format card hands none).
## - A kept make that fits is chosen from the card and kept in the block with its version; a version that lacks the cover's faces
##   keeps the old choice and says what it lacks; the Dex offers the role's own and the kept make that fits, never the one with no
##   faces (the control); "Its own" puts the role's own back and the block keeps nothing.
## - One book make plays both roles ([constant PropMakes.BOOK_FOLDS]): a kept book is offered for the pop-up's open book and its
##   desk's closed books, never the faceless one (control: a mug is offered any make); chosen for both, both wear it; a refine
##   through the open book brings the desk's choice to its version, and both wear the refine (control: a desk on rows of its own
##   keeps the version it was chosen at); the desk's books are built from it, and its own wear none of it (control).
## - The playing book takes the choice as the note sets it: the kept make stands in place of its own, the cover's words on its
##   faces - its title face moved, the title moves with it (control: the role's own again puts the title back where it was).
## - The book on the Props card is the note's book, nothing playing: its cover is read from the note as the show reads it - the
##   title, the author and the picture placed on the cover - and held until the words change (control: the note changed and
##   the section not told keeps what it read); built to be turned, and any version of it, it says the note's title and wears
##   the picture on a plate (controls: the make to be refined keeps its stand-in, and a section with no note shows it as
##   written, no plate). A refine of it is told what the show lays on it - the note's words, and that the plate is the make's
##   `cover` face - what the show works on it, and how its pictures are taken dressed; it places nothing (control: a section
##   with no note tells nothing of a cover).

const ROOT := "user://book_props_check"


## What a Format card is handed as the reading's panel: where it puts the sections it hands the Props card.
class FakePanel extends RefCounted:
	var prop_sections: Array = []
	var document_parts := {}


## The note's panel as a section asks it: the words its show would read, asked without a write.
class BookNote extends RefCounted:
	var doc := {}
	var asked := 0

	func book_words() -> Dictionary:
		asked += 1
		return doc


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
	Files.remove_tree(ROOT)
	Library.root = ROOT.path_join("library")
	Library.discard = Files.remove_tree
	_offered()
	_card()
	_chosen()
	_one_make()
	await _played()
	await _shown_book()
	Library.root = was_library
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("book_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## Which definitions offer the book's role.
func _offered() -> void:
	var roles := {}
	for k: Variant in ["book", "comic", "notebook", "popup", "tablet"]:
		roles[k] = BoundBookProps.role_of(k)
	_ok(roles == {"book": "bound_book", "comic": "bound_book", "notebook": "composition_book", "popup": "bound_book",
		"tablet": ""}, "every definition with a bound book offers its role, the tablet none (%s)" % str(roles))
	_ok(BoundBookProps.for_note({"format": "tablet"}) == null, "control: a definition with no bound book hands no section")


## The Format card hands the panel the book's section, and the tablet's hands none.
func _card() -> void:
	for k: Variant in ["book", "tablet"]:
		var panel := FakePanel.new()
		var card := FormatCard.new({"reading": true, "blocks": {"format": {"use": k}}, "workspace": panel})
		var books := panel.prop_sections.filter(func(s: Variant) -> bool: return s is BoundBookProps)
		var rows: Array = (books[0] as BoundBookProps).rows() if books.size() == 1 else []
		if k == "book":
			_ok(rows.size() == 1 and String((rows[0] as Dictionary)["key"]) == "role:bound_book"
				and String((rows[0] as Dictionary)["name"]) == "The bound book",
				"the novel's Format card hands the Props card the book's role, its one row (%s)" % str(rows.map(
					func(r: Dictionary) -> String: return String(r["key"]))))
		else:
			_ok(books.is_empty(), "control: the tablet's Format card hands the Props card no book (%d sections)"
				% panel.prop_sections.size())
		for s: Variant in books:
			(s as BoundBookProps).settle()
		card.free()


## A make chosen from the card, refined, offered on the Dex and put back.
func _chosen() -> void:
	var rows := PartRows.for_note({"format": "book"})
	var sec := BoundBookProps.for_note({"format": "book", "parts_rows": rows})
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


## One book make plays the pop-up's open book and its desk's closed books, and a refine through one reaches both.
func _one_make() -> void:
	var rows := PartRows.for_note({"format": "popup"})
	var sec := BoundBookProps.for_note({"format": "popup", "parts_rows": rows})
	var desk := TopRows.new("letter", func() -> int: return 7, rows)
	var alone := TopRows.new("letter", func() -> int: return 7)
	var own := PropMakes.own_of("bound_book")
	var thing: Dictionary = (own["thing"] as Dictionary).duplicate(true)
	thing["name"] = "green book"
	_ok(ThingLibrary.keep(thing, _cloth(own["materials"], "#1d7a3a"), "a green book").is_empty(), "the green book is kept")
	var name := String(ThingLibrary.read("green book").get("name", ""))
	var keys := func(shelf: PropSection) -> Array:
		return (shelf.offers() if shelf != null else []).map(func(o: Dictionary) -> String: return String(o["key"]))
	var for_books: Array = keys.call(desk.props().choices("books"))
	var for_book: Array = keys.call(sec.choices("role:bound_book"))
	var for_mug: Array = keys.call(desk.props().choices("mug"))
	_ok(PropMakes.fits("bound_book", thing) and PropMakes.fits("books", thing) and for_books.has("kept:" + name)
		and for_book.has("kept:" + name) and not for_books.has("kept:faceless book"),
		"one make plays both roles: the Dex offers the green book for the open book and the desk's books, never the faceless one (%s)"
			% str(for_books))
	_ok(for_mug.has("kept:faceless book"), "control: a desk thing that is no book is offered any make (%s)" % str(for_mug))
	desk.set_thing("books", true)
	_ok(sec.choose("bound_book", {"kept": name}).is_empty() and desk.choose("books", {"kept": name}).is_empty(),
		"the green book is chosen for the open book and the desk's books")
	_ok(_open_cloth(sec) == "#1d7a3a" and _desk_cloth(desk) == "#1d7a3a",
		"the open book and the desk's top book are the green book (%s, %s)" % [_open_cloth(sec), _desk_cloth(desk)])
	alone.set_thing("books", true)
	alone.set_make("books", {"kept": name})
	var vi := ThingLibrary.add_version(name, thing, _cloth(own["materials"], "#7a1d1d"), "a red cloth", "the gate")
	ThingLibrary.use_version(name, vi)
	var told := sec.refined("role:bound_book", name)
	var v := String(ThingLibrary.read(name).get("hash", ""))
	_ok(told.is_empty() and String(sec.make_of().get("v", "")) == v
		and String((desk.kept_makes().get("books", {}) as Dictionary).get("v", "")) == v,
		"a refine through the open book is the version the desk's books are chosen at too (%s)" % str(desk.kept_makes()))
	_ok(_open_cloth(sec) == "#7a1d1d" and _desk_cloth(desk) == "#7a1d1d",
		"the refine reaches both: the open book and the desk's books in its red cloth (%s, %s)" % [_open_cloth(sec),
			_desk_cloth(desk)])
	_ok(String((alone.kept_makes().get("books", {}) as Dictionary).get("v", "")) != v,
		"control: a desk on rows of its own keeps the version it was chosen at")
	var look := DressedTop.of("desk", 7, desk.picks())
	var got := DressedTop.generate({"look": look, "seed": 7}, {})
	var cloth := 0
	for t: Variant in got["things"]:
		if String((t as Dictionary)["key"]) == "books":
			for mi in ((t as Dictionary)["made"]["node"] as Node).find_children("*", "MeshInstance3D", true, false):
				cloth += 1 if String((mi as Node).get_meta("material", "")) == "book cloth" else 0
	_ok(cloth > 0, "the desk's books are built from the green book's make (%d meshes of its cloth)" % cloth)
	(got["root"] as Node).free()
	desk.choose("books", {})
	_ok(_desk_cloth(desk).is_empty(), "control: the desk's own books wear none of the green book's cloth")
	desk.props().settle()
	sec.settle()
	alone.free()
	desk.free()
	rows.free()


## [param mats] (a book's materials) with its cloth [param color].
func _cloth(mats: Dictionary, color: String) -> Dictionary:
	var out := mats.duplicate(true)
	out["book cloth"] = (out["book cloth"] as Dictionary).merged({"color": color}, true)
	return out


## The open book's cloth as [param sec] chooses its make.
func _open_cloth(sec: BoundBookProps) -> String:
	var sp := PropMakes.spec("bound_book", sec.make_of(), 1)
	return String(((sp.get("materials", {}) as Dictionary).get("book cloth", {}) as Dictionary).get("color", ""))


## The cloth of the desk's books worn as the make has it (the top book's), "" where none wears it, as [param desk] draws them.
func _desk_cloth(desk: TopRows) -> String:
	for t: Variant in DressedTop.of("desk", 7, desk.picks())["things"]:
		if String((t as Dictionary)["kind"]) == "books":
			var m: Dictionary = (t as Dictionary)["materials"]
			if _uses((t as Dictionary)["thing"], "book cloth") and m.has("book cloth"):
				return "#" + Color.html(String((m["book cloth"] as Dictionary)["color"])).to_html(false)
	return ""


## Whether a part of [param thing] or its groups is of material [param m].
func _uses(thing: Dictionary, m: String) -> bool:
	for p: Variant in thing.get("parts", []):
		if String((p as Dictionary).get("material", "")) == m or ((p as Dictionary).get("parts") is Array and _uses(p, m)):
			return true
	return false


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
	var title_at := func() -> Vector3:
		return ((bb.get("_make") as OpenMake).faces["title"] as OpenMake.Face).xf.origin
	var titled := func() -> FaceWords:
		for c in ((bb.get("_make") as OpenMake).faces["title"] as OpenMake.Face).node.get_children():
			if c is FaceWords:
				return c
		return null
	var own_at: Vector3 = title_at.call()
	var own_words: FaceWords = titled.call()
	_ok(own_words != null and own_words.text == String(bb.get("_cover_title")) and own_words.foil != null,
		"the book's title is not said on its make's title face, in that face's foil")
	var own := PropMakes.own_of("bound_book")
	var moved: Dictionary = (own["thing"] as Dictionary).duplicate(true)
	moved["name"] = "book titled low"
	for p: Variant in moved["parts"]:
		if String((p as Dictionary).get("name", "")) == "title":
			(p as Dictionary)["at"] = [-10.07, 0.0, 4.0]
	_ok(ThingLibrary.keep(moved, own["materials"], "a book with its title low").is_empty(), "the book titled low is kept")
	var choice := PropMakes.chosen({"kept": String(ThingLibrary.read("book titled low").get("name", ""))})
	var was_make: OpenMake = bb.get("_make")
	f.take_note({"bound_book": {"makes": {"bound_book": choice}}})
	bb.call("_land_make")
	var at: Vector3 = title_at.call()
	_ok(bb.get("_make") != was_make and titled.call() != null and titled.call() != own_words and at.z - own_at.z > 0.3,
		"the kept make stands in place of its own, its title on its own title face (%s, the own's at %s)" % [at, own_at])
	f.take_note({})
	bb.call("_land_make")
	var back: Vector3 = title_at.call()
	_ok(back.distance_to(own_at) < 1e-4, "control: the role's own again puts the title back (%s, was %s)" % [back, own_at])
	await get_tree().process_frame
	f.free()
	stage.free()
	feed.free()


## The book on the Props card is the note's book, playing or not.
func _shown_book() -> void:
	var src := "<!-- image (cover): a feather -->\n\nOnce there was a book.\n"
	var key := ""
	for im: Variant in Format.pictures_of("book", src):
		if String((im as Dictionary).get("placement", "")) == Illustrations.COVER:
			key = String(im["key"])
	var png := ProjectSettings.globalize_path(ROOT).path_join("cover.png")
	var img := Image.create(200, 300, false, Image.FORMAT_RGB8)
	img.fill(Color(0.2, 0.4, 0.7))
	Files.save_image(img, png)
	Illustrations.use_for_test({"index": {key: {"prompt": "a feather", "placement": "cover",
		"versions": [{"file": png, "sig": "", "at": 0}], "current": 0}}}, true)
	var panel := BookNote.new()
	panel.doc = {"source": src, "book": "The Feather Book", "author": "A. Writer"}
	var sec := BoundBookProps.for_note({"format": "book", "workspace": panel, "path": ""})
	var role := "role:" + BoundBookProps.role_of("book")
	var c := sec.cover()
	_ok(not key.is_empty() and c.get("title") == "The Feather Book" and c.get("author") == "A. Writer" and c.get("subtitle") == ""
		and c.get("file") == png, "the cover is read from the note: its title, its author and its picture (%s)" % str(c))
	sec.cover()
	panel.doc = {"source": src, "book": "Another Book", "author": "A. Writer"}
	_ok(panel.asked == 1 and sec.cover().get("title") == "The Feather Book",
		"control: the note changed and the section not told, it keeps what it read (asked %d)" % panel.asked)
	sec.words_changed()
	_ok(sec.cover().get("title") == "Another Book", "told the words changed, it reads the cover again")
	var got: Dictionary = await sec.model_of(role)
	var seen := _worn(got.get("node"))
	_ok("Another Book" in (seen["words"] as Array) and "A. Writer" in (seen["words"] as Array) and int(seen["plates"]) == 1
		and not ("Title" in (seen["words"] as Array)),
		"built to be turned, it says the note's title and author and wears the picture (%s)" % str(seen))
	var written := sec.prop_of(role)
	var stand_in := ((written["thing"] as Dictionary)["parts"] as Array).filter(func(p: Dictionary) -> bool:
		return String(p.get("name", "")) == "title")
	_ok(String((stand_in[0] as Dictionary).get("text", "")) == "Title", "control: the make to be refined keeps its stand-in")
	var version: Dictionary = await sec.shown_as(role).call(written["thing"], written["materials"], "v")
	var worn := _worn(version.get("node"))
	_ok("Another Book" in (worn["words"] as Array) and int(worn["plates"]) == 1, "a version of it is shown the same (%s)"
		% str(worn))
	var bare := BoundBookProps.for_note({"format": "book"})
	var plain: Dictionary = await bare.model_of(role)
	var as_written := _worn(plain.get("node"))
	_ok(bare.cover().is_empty() and "Title" in (as_written["words"] as Array) and int(as_written["plates"]) == 0
		and not bare.shown_as("no such row").is_valid(),
		"control: a section with no note shows the make as written, no plate (%s)" % str(as_written))
	var scene := sec.scene_of(role)
	var make: Dictionary = written["thing"]
	var plateless: Dictionary = make.duplicate(true)
	plateless["parts"] = (make["parts"] as Array).filter(func(p: Dictionary) -> bool: return String(p.get("name", "")) != "cover")
	var plated: Dictionary = plateless.duplicate(true)
	(plated["parts"] as Array).append({"shape": "face", "name": "cover", "size": [6, 6], "at": [-8, 1, 0], "material": "cloth"})
	var told := String((scene["wears"] as Callable).call(plateless))
	_ok(told.contains("This make has none") and String((scene["wears"] as Callable).call(plated)).contains("This make has one"),
		"told of the plate by the version rendered: one with no `cover` face, and one given it")
	_ok(told.contains("Another Book") and told.contains("`cover`") and not told.contains("{{") and told.contains("PLATE")
		and scene.get("views") is Callable
		and not String(scene.get("needs", "")).is_empty() and scene.get("lacks") is Callable and not scene.has("place"),
		"a refine of the book is told what the show lays on it and shown it dressed, and places nothing (%s)" % told)
	_ok(String((bare.scene_of(role)["wears"] as Callable).call(make)).is_empty() and sec.scene_of("no such row").is_empty(),
		"control: a section with no note tells a refine nothing of a cover")
	for g: Dictionary in [got, version, plain]:
		if g.get("node") is Node:
			(g["node"] as Node).free()
	sec.settle()
	bare.settle()


## What built book [param node] wears: `{words, plates}` - what its faces say, and how many cover plates show on it.
func _worn(node: Variant) -> Dictionary:
	var out := {"words": [], "plates": 0}
	var todo: Array = [node] if node is Node else []
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is FaceWords:
			(out["words"] as Array).append((n as FaceWords).text)
		elif n is Mounted and (n as Mounted).visible:
			out["plates"] = int(out["plates"]) + 1
		todo.append_array(n.get_children())
	return out
