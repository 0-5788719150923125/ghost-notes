extends PropSection
class_name BookProps

## BookProps - the bound book on a note's Props card ([PropsCard]): an entry for the role its definition's bound book plays
## ([BoundBookPart]'s `role`, [PropMakes]) - its picture, its name and size - whose Choose… opens the Dex on every make that may
## play it ([MakeShelf]: the role's own and every kept prop with the parts and faces the book works), and whose picture turns it
## in 3D, where it is refined into versions the book then follows ([method refined]). The choice is the note's, kept in the bound
## book's `makes` among the Format card's rows ([PartRows]) and stood by the playing book at once. Handed to the panel by the
## Format card for every definition with a bound book ([constant FormatPart.PARTS] `props`); a definition with none hands none.
##
## Test: tests/world/book_props_check.gd.

## The part whose role it offers, by its key in a definition.
const PART := "bound_book"

## Where kept props and their versions are, and every picture.
var library := LibraryProps.new()
var _role := ""
var _rows: PartRows = null       # the Format card's rows the choice is kept on, null where there are none


## The bound book of format [param ctx]`.format` on its note's Props card, the choice kept on [param ctx]`.parts_rows`; null where
## the definition has no bound book.
static func for_note(ctx: Dictionary) -> BookProps:
	var role := role_of(String(ctx.get("format", "")))
	if role.is_empty():
		return null
	var sec := BookProps.new()
	sec._role = role
	sec._rows = ctx.get("parts_rows") as PartRows
	return sec


## The role format [param key]'s bound book plays; "" where its definition has no bound book, or it plays no role.
static func role_of(key: String) -> String:
	for p in (Format.REGISTRY.get(key, {}) as Dictionary).get("parts", []):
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
	var line := PackedStringArray([String(row["label"])])
	if not library.pictures.size_of(h).is_empty():
		line.append(library.pictures.size_of(h))
	var as_kept := String(library.kept_by_hash().get(h, ""))
	if not as_kept.is_empty():
		line.append("in your library as %s" % as_kept)
	var verbs: Array = [{"key": "choose", "label": "Choose…", "opens": true,
		"tip": "Pick another to play the book, from your library. Whichever it is, the book is read from it the same way."}]
	if not choice.is_empty():
		verbs.append({"key": "own", "label": "Its own", "tip": "Back to the book's own make."})
	return [{"key": "role:" + _role, "name": PropMakes.name_of(_role, choice), "line": " - ".join(line),
		"tip": String(row["blurb"]), "group": "book",
		"picture": library.pictures.of(h, sp[1], sp[2]) if not h.is_empty() else null, "verbs": verbs,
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


func model_of(key: String) -> Dictionary:
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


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
