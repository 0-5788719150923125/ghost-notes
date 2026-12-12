extends PropSection
class_name BookProps

## BookProps - the bound book on a note's Props card ([PropsCard]): an entry for the role its definition's bound book plays
## ([BoundBookPart]'s `role`, [PropMakes]) - its picture, its name and size, THE BOOK AS THE SHOW HAS IT, playing or not: saying
## the note's title and author and wearing its painted cover ([method cover], read from the note as the show reads it; [method
## lay_cover]), every version of it too ([method shown_as]) - whose Choose… opens the Dex on every
## make that may play it ([MakeShelf]: the role's own and every kept prop with the parts and faces the book works), and whose
## picture turns it in 3D, where it is refined into versions the book then follows ([method refined]). The choice is the note's,
## kept in the bound book's `makes` among the Format card's rows ([PartRows]) and stood by the playing book at once. Handed to the
## panel by the Format card for every definition with a bound book ([constant FormatPart.PARTS] `props`); a definition with none
## hands none.
##
## Test: tests/legacy/bespoke/book_props_check.gd.

## The part whose role it offers, by its key in a definition.
const PART := "bound_book"

## Where kept props and their versions are, and every picture.
var library := LibraryProps.new()
var _role := ""
var _rows: PartRows = null       # the Format card's rows the choice is kept on, null where there are none
var _format := ""                # the format the book is of
var _panel: Object = null        # the note's panel: its `book_words` are what the show reads, asked without a write
var _note := ""                  # the note's path
var _words := 0                  # counts the note's words changing ([method words_changed])
var _cover := {}                 # the note's cover, held...
var _cover_at := ""              # ...as of this
var _cover_id := ""              # ...and what tells one cover from another
var _paint := {}                 # a cover picture's file -> `{picture, seen}`, read once


## The bound book of format [param ctx]`.format` on its note's Props card, the choice kept on [param ctx]`.parts_rows`; null where
## the definition has no bound book.
static func for_note(ctx: Dictionary) -> BookProps:
	var role := role_of(String(ctx.get("format", "")))
	if role.is_empty():
		return null
	var sec := BookProps.new()
	sec._role = role
	sec._rows = ctx.get("parts_rows") as PartRows
	sec._format = String(ctx.get("format", ""))
	sec._panel = ctx.get("workspace") as Object
	sec._note = String(ctx.get("path", ""))
	return sec


## The role format [param key]'s bound book plays; "" where its definition has no bound book, or it plays no role.
static func role_of(key: String) -> String:
	for p: Variant in (Format.REGISTRY.get(key, {}) as Dictionary).get("parts", []):
		if p is Dictionary and String((p as Dictionary).get("part", "")) == PART:
			var told: Dictionary = (p as Dictionary).get("settings", {}) if (p as Dictionary).get("settings") is Dictionary \
				else {}
			var role := String(told.get("role", (BoundBookPart.FIELDS["role"] as Dictionary)["default"]))
			return role if PropMakes.ROLES.has(role) else ""
	return ""


func groups() -> Array:
	return [{"key": "book", "label": "The book",
		"tip": "The book the note is read from: Choose… another make to play it, or open its picture to refine it."}]


func rows() -> Array:
	var choice := make_of()
	var row: Dictionary = PropMakes.ROLES[_role]
	var sp := _spec(choice)
	var h := String(sp[0])
	var c := cover()
	var shown := h if c.is_empty() or h.is_empty() else h + _cover_id
	var line := PackedStringArray([String(row["label"])])
	if not library.pictures.size_of(shown).is_empty():
		line.append(library.pictures.size_of(shown))
	var as_kept := String(library.kept_by_hash().get(h, ""))
	if not as_kept.is_empty():
		line.append("in your library as %s" % as_kept)
	var verbs: Array = [{"key": "choose", "label": "Choose…", "opens": true,
		"tip": "Pick another to play the book, from your library. Whichever it is, the book is read from it the same way."}]
	if not choice.is_empty():
		verbs.append({"key": "own", "label": "Its own", "tip": "Back to the book's own make."})
	return [{"key": "role:" + _role, "name": PropMakes.name_of(_role, choice), "line": " - ".join(line),
		"tip": String(row["blurb"]), "group": "book",
		"picture": _pictured(shown, sp, c), "verbs": verbs,
		"remove_off": "The note is read from the book: Choose… another to play it."}]


## The make chosen for the book's role now ({} for its own).
func make_of() -> Dictionary:
	var makes: Variant = _rows.value(PART, "makes") if _rows != null else {}
	var c: Variant = (makes as Dictionary).get(_role, {}) if makes is Dictionary else {}
	return (c as Dictionary).duplicate(true) if PropMakes.valid_for(_role, c) else {}


## Role [param role] played by [param choice] from now ({} its own): kept among the Format card's rows, which hand it to the
## playing book. "" done, else why not.
func choose(role: String, choice: Dictionary) -> String:
	if role != _role or not PropMakes.valid_for(role, choice) or choice.has("aside"):
		return "nothing here takes that"
	if _rows == null:
		return "the Format card keeps no choice for this book"
	_rows.put(PART, "makes", {} if choice.is_empty() else {role: PropMakes.chosen(choice)})
	PropMakes.follow(_rows, String(choice.get("kept", "")))
	return ""


func act(key: String, verb: String) -> String:
	if key != "role:" + _role:
		return "nothing here does that"
	if verb == "own":
		return choose(_role, {})
	return "nothing here does that"


func choices(key: String) -> PropSection:
	if key != "role:" + _role:
		return null
	return MakeShelf.of(_role, 1, library, self, make_of)


func prop_of(key: String) -> Dictionary:
	if key != "role:" + _role:
		return {}
	var choice := make_of()
	var sp := _spec(choice)
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": PropMakes.name_of(_role, choice), "thing": sp[1], "materials": sp[2], "hash": String(sp[0])}


## The book as the show has it: its make saying the note's title and author, the cover's picture laid on it.
func model_of(key: String) -> Dictionary:
	if key != "role:" + _role:
		return {}
	var sp := _spec(make_of())
	if (sp[1] as Dictionary).is_empty():
		return {}
	return await _model(sp[1], sp[2], String(sp[0]))


## A version of the book is shown as the role plays it and the show has it.
func shown_as(key: String) -> Callable:
	return _version if key == "role:" + _role else Callable()


func _version(thing: Dictionary, materials: Dictionary, h: String) -> Dictionary:
	return await _model(PropMakes.lettered(_role, thing), materials, h)


## Book make [param thing] built to be turned ([method PropStudio.model]) as the show has it; as written where the note's
## cover is not known.
func _model(thing: Dictionary, materials: Dictionary, h: String) -> Dictionary:
	var c := await _painted(cover())
	if c.is_empty():
		return await PropStudio.model(thing, materials, h)
	return await PropStudio.model(BookMake.worded(thing, c), materials, h, func(b: Dictionary) -> void: lay_cover(b, c))


## The show the book is in, for a refine ([method PropSection.scene_of]): what it works on the book (`needs`, `lacks`), what it
## lays on it (`wears`) and its pictures taken dressed (`views`). It places nothing.
func scene_of(key: String) -> Dictionary:
	if key != "role:" + _role:
		return {}
	var role := _role
	return {"needs": RoleDesign.needs_text(role),
		"lacks": func(thing: Dictionary) -> PackedStringArray: return PropMakes.missing(role, thing, true),
		"wears": wears, "views": _views}


## What the show lays on the book that [param thing] (a make of it, or a draft of one) does not write, as an agent refining it is
## told: the note's words on its lettered faces, and the painted cover's plate - the make's `cover` face, or where it lies on a
## make with none. "" where the note's cover is not known.
func wears(thing: Dictionary) -> String:
	var c := cover()
	if c.is_empty():
		return ""
	var own := PropMakes.faces_of(thing.get("parts", []) if thing.get("parts") is Array else []).has("cover")
	var said := PackedStringArray()
	for nm: Variant in BookMake.WORDS:
		said.append("`%s` \"%s\"" % [nm, String(c.get(nm, ""))])
	var out := PackedStringArray(["THE SHOW DRESSES THIS BOOK, and the pictures show it dressed. It lies open on its cover, so the "
		+ "last picture shows it turned over: its cover as a reader sees it, the front board at the right. Its lettered faces say the note's "
		+ "own words in place of their `text` (now %s; an empty one says nothing), each in its face's LETTERING. "
			% ", ".join(said)
		+ "Another note's words are other lengths: a lettered face is sized for its lettering, and its `text` stays a stand-in."])
	if not String(c.get("file", "")).is_empty():
		var held: Dictionary = _paint.get(String(c["file"]), {})
		var pic := ""
		if held.get("picture") is Texture2D:
			var px := (held["picture"] as Texture2D).get_size()
			var seen: BoundBookPart.CoverPicture = held.get("seen")
			pic = " The picture is %d x %d, %s." % [int(px.x), int(px.y), "its subject on a plain ground, which fills the plate"
				if seen != null and seen.plain else "painted to its edges, so it shows whole with the plate's shape or smaller"]
		out.append("The note's painted cover picture lies on a PLATE on the outside of the front board, and stands whole inside "
			+ "it.%s THE PLATE IS THE MAKE'S `cover` FACE: a face named `cover` on the front board, placed and turned as the "
				% pic
			+ "title's face is, and the plate is exactly that face - where it is, how wide and how tall (a square face is a square "
			+ "plate). %s To move the plate or change its size or shape, write or change the `cover` face, clear of the lettered "
				% ("This make has one." if own else "This make has none, so the plate takes a square between the title's face "
				+ "and the author's.")
			+ "faces. The title's and the author's faces only size their lettering, and the boards are the book: none of them "
			+ "changes for the plate.")
	return "\n".join(out)


## A version's pictures for a refine, taken as the show has it ([method PropStudio.views]): as it lies open, and turned over -
## its cover.
func _views(thing: Dictionary, materials: Dictionary, h: String, dir: String) -> Array:
	var c := await _painted(cover())
	if c.is_empty():
		return await PropStudio.views(thing, materials, h, dir)
	var worn := BookMake.worded(PropMakes.lettered(_role, thing), c)
	var dress := func(b: Dictionary) -> void: lay_cover(b, c)
	# (it lies open on its cover: turned over, its cover is seen)
	return await PropStudio.views(worn, materials, h, dir, dress) + await PropStudio.views(worn, materials, h, dir, dress, true)


## The row's picture, kept as [param shown]: the make [param sp] as written where the note's cover is not known, else the book
## wearing cover [param c] (never kept on the disk: it changes as the note is typed).
func _pictured(shown: String, sp: Array, c: Dictionary) -> Variant:
	if shown.is_empty():
		return null
	if c.is_empty():
		return library.pictures.of(shown, sp[1], sp[2])
	return library.pictures.of_made(shown, func() -> Dictionary:
		var got: Dictionary = await _model(sp[1], sp[2], String(sp[0]))
		return {"node": got["node"], "size": got["box"]} if got.get("node") is Node3D else {}, false)


## The note's words have changed: its cover is read again when next asked ([FormatCard]).
func words_changed() -> void:
	_words += 1


## The cover of the note's book, read from the note as the show reads it: its `title`, `subtitle` and `author` ([method
## BoundBookPart.cover_words] of the panel's `book_words`, a read that writes nothing), the `file` of its picture ("" for none:
## the format's picture placed on the cover, [method Format.pictures_of]) and how that is fitted (`scale`, `shift`: the format's
## `cover_fit_of_note`; `most`, `margin`: the book's rows). Held until the words, a picture or the fit changes. {} where the
## note's words are not known (a section with no panel).
func cover() -> Dictionary:
	if _panel == null or not is_instance_valid(_panel) or not _panel.has_method("book_words"):
		return {}
	var fit: Dictionary = Format.of_note(_format, "cover_fit_of_note", [_note], {})
	var at := "%d|%d|%s" % [_words, Illustrations.revision, fit]
	if at == _cover_at:
		return _cover
	_cover_at = at
	var doc: Dictionary = _panel.call("book_words")
	_cover = BoundBookPart.cover_words(doc)
	_cover["file"] = ""
	for im: Variant in Format.pictures_of(_format, String(doc.get("source", "")), _note):
		if String((im as Dictionary).get("placement", "")) == Illustrations.COVER:
			_cover["file"] = Illustrations.path_for(String((im as Dictionary).get("key", "")))
			break
	_cover["scale"] = float(fit.get("scale", 1.0))
	_cover["shift"] = fit.get("shift", Vector2.ZERO)
	_cover["most"] = float(_told("cover_most"))
	_cover["margin"] = float(_told("cover_margin"))
	_cover_id = "-%x" % hash(str(_cover))
	# (asked before the note's words are in its box: asked again at the next look)
	if String(doc.get("source", "")).is_empty():
		_cover_at = ""
	return _cover


## What the book is told of [param field]: the note's row, else the definition's, else the part's own default.
func _told(field: String) -> Variant:
	var v: Variant = _rows.value(PART, field) if _rows != null else null
	if v != null:
		return v
	for p: Variant in (Format.REGISTRY.get(_format, {}) as Dictionary).get("parts", []):
		if p is Dictionary and String((p as Dictionary).get("part", "")) == PART \
			and (p as Dictionary).get("settings") is Dictionary \
				and ((p as Dictionary)["settings"] as Dictionary).has(field):
			return ((p as Dictionary)["settings"] as Dictionary)[field]
	return (BoundBookPart.FIELDS[field] as Dictionary)["default"]


## Cover [param c] with its picture read - `picture`, and how it is `seen` ([BoundBookPart.CoverPicture]) - on a worker, once
## for a file; as it is where it has none.
func _painted(c: Dictionary) -> Dictionary:
	var file := String(c.get("file", ""))
	if file.is_empty():
		return c
	if not _paint.has(file):
		var box := [null, null, false]
		Workers.release(WorkerThreadPool.add_task(func() -> void:
			var img := Image.load_from_file(file)
			if img != null and not img.is_empty():
				box[1] = BoundBookPart.CoverPicture.of(img)
				PictureMips.make(img)
				box[0] = img
			box[2] = true, false, "a book's cover"))
		while not box[2]:
			await (Engine.get_main_loop() as SceneTree).process_frame
		_paint[file] = {"picture": ImageTexture.create_from_image(box[0]) if box[0] != null else null, "seen": box[1]}
	return c.merged(_paint[file])


## Cover [param c]'s picture laid on built book [param b] where the playing book lays it ([method BoundBookPart.cover_room],
## [CoverPlate]), its words standing clear of it. Nothing where there is no picture.
static func lay_cover(b: Dictionary, c: Dictionary) -> void:
	if not (c.get("picture") is Texture2D):
		return
	var geo := BoundBookPart.place(b)
	if geo.is_empty():
		return
	var frame: Transform3D = geo["frame"]
	var front: AABB = geo["front"]
	var room := BoundBookPart.cover_room(BoundBookPart.board_of(front), Vector2(front.size.x, front.size.z), geo["faces"],
		float(c.get("margin", 0.0)))
	var plate := CoverPlate.new()
	# (laid in the book's own units, as the playing book lays it: the make's node is in meters)
	plate.transform = frame.affine_inverse() * (room["xf"] as Transform3D) \
		* Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, BoundBookPart.PLATE_LIFT))
	plate.lay(room["size"], c["picture"], c.get("seen"), float(c.get("most", 1.0)), float(c.get("scale", 1.0)),
		c.get("shift", Vector2.ZERO), BoundBookPart.PLATE_GAP)
	(b["node"] as Node3D).add_child(plate)
	var rig := PropRig.new(b)
	for nm: Variant in BookMake.WORDS:
		var w := rig.say(nm, String(c.get(nm, "")))
		if w != null:
			w.stand_off(BoundBookPart.words_off(frame.basis.x.length()))


## The book's prop is said, kept, to be what the role is.
func keep_line(_key: String) -> String:
	return String((PropMakes.ROLES[_role] as Dictionary)["blurb"])


func versions_of() -> PropVersions:
	return library.versions_of()


## The book refined is played by the prop kept from it, every version of which it then follows - where the version used still has
## what the book works on it ([method PropMakes.choose_kept]); one that lacks it leaves the choice as it was, saying what.
func refined(key: String, name: String) -> String:
	if key != "role:" + _role:
		return ""
	var r := PropMakes.choose_kept(_role, name, make_of())
	if not String(r["why"]).is_empty():
		return "%s, so the book cannot be read from it" % r["why"]
	return choose(_role, r["choice"]) if bool(r["changed"]) else ""


func pictures_from() -> Object:
	return library.pictures


## The pictures being taken waited for: before what holds this section goes.
func settle() -> void:
	if library != null:
		library.settle()


## The role's make for [param choice] as written, worked out once (a kept one again once its file changes, [method
## PropMakes.now_key]): `[hash, thing, materials]`.
func _spec(choice: Dictionary) -> Array:
	return made_once("%s|%s" % [_role, PropMakes.now_key(choice)],
		func() -> Array: return PropMakes.written(PropMakes.spec(_role, choice, 1)))
