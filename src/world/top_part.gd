extends FormatPart
class_name TopPart

## TopPart - a top dressed round what a format shows on it ([TopDress]): a desk under an open book, a counter under a screen. Its
## set is the definition's to name (`top`, a row of data/sets/ that has one); which of it, what is on it and what plays each thing
## are the note's rows (the part `desk_look`), its light the note's Environment. Dressed as the document says and again as it
## changes, and as its number alone draws it until there is one. What lies on it says where it is seen from widest (`top_seen`).
## Beside `desk_look`, `world`, `set` (its `dressed_top` generator) and `environment` in a definition.
##
## A page a pen writes on may lie on it (the format's `page`, a pad's: [PagePart]): drawn in its look, its pages handed to the set
## to stand, a pen by it for each the gestures say (`pens_lying`). The part that lays that page out asks for it to be dressed
## (`dress_top`) once it has, so the pens are known.
##
## Test: tests/format/popup_check.gd, tests/format/tablet_camera_check.gd, tests/format/browsing_unit.gd,
## tests/legacy/bespoke/letter_check.gd.

const FIELDS := {
	"top": {"label": "Top", "type": "ref", "to": "sets", "default": "",
		"blurb": "The set whose top it is (data/sets/, one with a `top`)."},
	"salt": {"label": "Salt", "type": "text", "default": "",
		"blurb": "What its number is drawn with, beside the note's title, where the note's rows give none: the format's key and `desk` where left out."},
	"rows": {"label": "Its rows", "type": "key", "default": "format",
		"blurb": "The block of the document that says what is on it: `format`, the Format card's with its own rows over it (`desk_look`), or another that holds it whole."},
	"number": {"label": "Its number", "type": "list", "of": {"type": "text"}, "default": ["rows/seed"],
		"blurb": "Where its number is in the document, `block/field` (`rows/...` its rows): the first that gives one over 0, else the note's own, from its title."},
	"inks_name": {"label": "Inks the name", "type": "toggle", "default": false,
		"blurb": "The opening's name in the ink its page is written in, dark over pale paper."},
	"widest": {"label": "Widest", "type": "map", "default": {}, "fields": {
		"dist": {"label": "Distance", "type": "meters", "default": 1.45},
		"pitch": {"label": "Pitch", "type": "degrees", "default": 74.0}},
		"blurb": "The widest it is framed: how far its eye stands and how steeply it looks down, what its room's light is laid out for."},
}

var _top := TopDress.new("")
var _salt := ""
var _waits := false               # the document changed, and its page is not laid out again yet


func took_parts() -> void:
	_top = TopDress.new(String(setting("top")))
	_top.widest = Schema.filled(setting("widest"), FIELDS["widest"])
	_top.vfov = float(format.part_by("world").setting("fov"))
	_top.page = format.part_by("page")


## (the format knows its key only once its parts are made)
func mount(_st: SubViewport) -> void:
	_salt = TopDress.salt_of(format.key)


## Dressed before its first frame, one of its own until a document says otherwise.
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if _waits or _top.look.is_empty():
		dress_top()


## What the document says of it, taken as it changes: its rows, the Environment card's block and the title its number falls back
## on.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if not _top.look.is_empty() and not (changed.has(String(setting("rows"))) or changed.has("environment")
			or changed.has("title") or changed.has("parts")):
		return
	if _top.page != null:
		_waits = true
		return
	_dress_as(doc)


## It dressed as the document says now, [param over] laid over its blocks (a page laid out from a block of its own).
func dress_top(over := {}) -> void:
	_waits = false
	_dress_as(format.document.merged(over, true))


func _dress_as(doc: Dictionary) -> void:
	var block := String(setting("rows"))
	var rows: Dictionary = doc.get(block, {}) if doc.get(block) is Dictionary else {}
	var own := format.part_by("desk_look")
	if own != null and block == "format":
		rows = own.over(rows)
	_dress(rows, Surroundings.sanitize(Format.environment_of(format, doc)), _number(doc, rows))


## Its number as document [param doc] and its [param rows] give it (its `number`).
func _number(doc: Dictionary, rows: Dictionary) -> int:
	for path: String in setting("number"):
		var from: Variant = rows if path.get_slice("/", 0) == "rows" else doc.get(path.get_slice("/", 0))
		var n: Variant = (from as Dictionary).get(path.get_slice("/", 1)) if from is Dictionary else null
		if (n is float or n is int) and int(n) > 0:
			return int(n)
	return TopDress.number({}, String(doc.get("title", "")), _salt)


func _dress(rows: Dictionary, env: Dictionary, number: int) -> void:
	if format.world_root == null and _top.page == null:
		return
	_top.dress(format, rows, env, number, int(format.asked("pens_lying", [], 0)))
	if bool(setting("inks_name")) and _top.look.has("ink"):
		var name_of := format.asked("opening_title") as TitleCard
		if name_of != null:
			name_of.ink = _top.look["ink"]


## Its look ([method DressedTop.of]), {} before it is first dressed.
func top_look() -> Dictionary:
	return _top.look


## What it hands its EnvironmentPart: the wide view and its lens as they are now.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var from: Transform3D = format.asked("top_seen", [], Transform3D()) if not _top.look.is_empty() else Transform3D()
	return _top.environment_inputs(from, format.world_camera.fov if format.world_camera != null else _top.vfov)
