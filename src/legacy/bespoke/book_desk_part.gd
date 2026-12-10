extends FormatPart
class_name BookDeskPart

## BookDeskPart - a bound book lying open on the Letter's desk ([DeskDress]): the book at its real size, a page
## [code]page_m[/code] wide, its floor on the desk's top; the desk's look from the note's rows ([DeskLookPart]) and its
## Environment; its top and the things on it stood by the format's set (its `desk` generator, and what a definition or an episode
## writes beside it); its lamp, candles and room light. Beside `desk_look`, `world`, `set`, `environment` and `bound_book` in a
## definition.
##
## The pop-up book hosts its own desk ([PopupPart]): one of the two in a definition, never both.
##
## Test: tests/world/passages_unit.gd (the study's definition stands on it).

const FIELDS := {
	"page_m": {"label": "Page width", "type": "meters", "default": 0.19,
		"blurb": "How wide one page of the book is on the desk."},
	"salt": {"label": "Desk salt", "type": "text", "default": "book desk",
		"blurb": "What the desk's number is drawn with where the note's rows give none."},
}

var book: OpenBook
var _desk := DeskDress.new()
var _page_m := 0.19
var _salt := "book desk"


func took_parts() -> void:
	book = format.asked("the_bound_book")
	book.build_world = book_build_world
	_page_m = maxf(float(setting("page_m")), 0.01)
	_salt = String(setting("salt"))


## The book's world built ([member OpenBook.build_world]): the bound book's own, then the book at its real size on the desk and
## its plain desk hidden.
func book_build_world() -> void:
	format.answerer("the_bound_book").call(&"_build_world_own")
	book.node.scale = Vector3.ONE * _page_m
	book.node.position = Vector3(0.0, LegalPad.DESK_Y + 0.075 * _page_m, 0.0)
	book.desk_plane.visible = false
	DeskDress.shape_lamp(book.lamp)
	_desk.light.format = format.answerer("the_bound_book")
	_desk.light.root = book.root3


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	var bare := _desk.look.is_empty()
	if bare:
		# (a desk of its own until a document says otherwise)
		_dress({}, Surroundings.sanitize({}), "")
	_desk.light.tick(maxf(format.feed.show_time(), 0.0))


## What the document says of the desk, taken as it changes: the Format card's desk rows, the Environment card's block and the
## title the desk's number falls back on.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if not _desk.look.is_empty() and not (changed.has("format") or changed.has("environment") or changed.has("title")
			or changed.has("parts")):
		return
	var rows: Dictionary = doc.get("format", {}) if doc.get("format") is Dictionary else {}
	var lk := format.part_by("desk_look")
	if lk != null:
		rows = lk.call(&"rows_over", rows)
	_dress(rows, Surroundings.sanitize(Format.environment_of(format, doc)), String(doc.get("title", "")))


func _dress(rows: Dictionary, env: Dictionary, title: String) -> void:
	if book.root3 == null:
		return
	_desk.lit_by(book.lamp, book.fill)
	_desk.dress(format, rows, env, DeskDress.number(rows, title, _salt))


## The desk's set has stood ([SetPart]): its room light and candles lit.
func set_stood(stood: Dictionary) -> void:
	_desk.stood(stood, book.root3)


## What the desk hands its EnvironmentPart: the wide view and its lens as they are now.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	return _desk.environment_inputs(_wide_camera() if not _desk.look.is_empty() else Transform3D(), book.cam.fov)


## The desk's own lights as the environment tunes them: the lamp and each kind of candle.
func environment_tune() -> void:
	_desk.shine()


## Where the wide view's camera stands, in the world.
func _wide_camera() -> Transform3D:
	var w: Dictionary = format.asked("framing_wide", [], {})
	var p := deg_to_rad(float(w["pitch"]))
	var aim := book.node.position + (w["aim"] as Vector3) * _page_m
	var at := aim + Vector3(0.0, sin(p), cos(p)) * float(w["dist"]) * _page_m
	return Transform3D(Basis.IDENTITY, at).looking_at(aim, Vector3.UP)


## The desk's candles burn as long as the book is in the world.
func _exit_tree() -> void:
	_desk.light.release()
