extends FormatPart
class_name TopPart

## TopPart - the top a format is shown at, with what is on it, stood by the format's [SetPart] (its generator `laid_top`,
## [LaidTop]) and kept as what it follows changes (its `follows`): the document, or the script walked.
##
## DRESSED ROUND WHAT A FORMAT SHOWS ON IT ([TopDress]): a desk under an open book, a counter under a screen. Its
## set is the definition's to name (`top`, a row of data/sets/ that has one); which of it, what is on it and what plays each thing
## are the note's rows (the part `desk_look`), its light the note's Environment. Dressed as the document says and again as it
## changes, and as its number alone draws it until there is one. What lies on it says where it is seen from widest (`top_seen`).
## Beside `desk_look`, `world`, `set` and `environment` in a definition.
##
## A page a pen writes on may lie on it (the format's `page`, a pad's: [PagePart]): drawn in its look, its pages handed to the set
## to stand, a pen by it for each the gestures say (`pens_lying`). The part that lays that page out asks for it to be dressed
## (`dress_top`) once it has, so the pens are known.
##
## LAID FROM ITS `recipe` (data/layouts/): stood for the labels the script names, what it works, its number and what the note
## chose for its things, stood again whenever one of those changes while the reading is kept where it is; what its things have
## printed on them drawn here (the recipe's `faces`), a printed page's dates counted from the document's `night`; and every other
## part handed what the note keeps of the things (its `took_makes(makes)`: a screen's color, a trace's). Each frame, once every
## part has advanced - the camera first - the world is posed whole with what the parts feed it ([method Format.part_frame]): it is
## written last in its definition. A pure function of show time.
##
## Test: tests/world/own_lights_check.gd, tests/world/dispatch_check.gd (a recipe's), tests/format/popup_check.gd,
## tests/format/tablet_camera_check.gd, tests/format/browsing_unit.gd, tests/world/letter_check.gd.

const Macros := preload("res://src/core/macros.gd")

const FIELDS := {
	"follows": {"label": "Follows", "type": "choice", "options": ["document", "script"], "default": "document",
		"blurb": "What it is stood for: the note's document, or the script its voice reads - the labels it names and what it works."},
	"recipe": {"label": "Recipe", "type": "ref", "to": "layouts", "default": "",
		"blurb": "The recipe it is laid from (data/layouts/); none, and it is dressed as its set says."},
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

## What is chosen for a recipe's things, as it was last stood ([method LaidTop.makes_of]), and the top standing (null before).
var makes := {}
var top: LaidTop = null

var _top := TopDress.new("")
var _recipe := ""                      # the recipe it is laid from, "" for a top dressed
var _salt := ""
var _placed := {}                       # where a hand put its things
var _labels := PackedStringArray()
var _wants := {}                        # the things the script uses that only some tops have
var _seed := 1
var _built_for := ""
var _printed := {}                      # each name its things are printed by -> its [Faces.Shown]
var _dated := {}                        # ...and what of it is counted from the night
var _night := "?"                       # the night last printed; none yet
var _waits := false               # the document changed, and its page is not laid out again yet


func took_parts() -> void:
	_recipe = String(setting("recipe"))
	_top = TopDress.new(String(setting("top")))
	_top.widest = Schema.filled(setting("widest"), FIELDS["widest"])
	_top.vfov = float(format.part_by("world").setting("fov"))
	_top.page = format.part_by("page")


## (the format knows its key only once its parts are made)
func mount(_st: SubViewport) -> void:
	_salt = TopDress.salt_of(format.key)
	if not _is_laid():
		return
	format.poses_parts = false
	var faces: Dictionary = Layout.recipe(_recipe).get("faces", {})
	for k: String in faces:
		var row: Dictionary = faces[k]
		_printed[k] = Faces.shown(self, Data.read("faces", String(row["face"])))
		if row.has("dated"):
			_dated[k] = row["dated"]


func _is_laid() -> bool:
	return not _recipe.is_empty()


## Dressed before its first frame, one of its own until a document says otherwise.
func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if not _is_laid() and (_waits or _top.look.is_empty()):
		dress_top()


## What the document says of it, taken as it changes: its rows, the Environment card's block and the title its number falls back
## on.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if _is_laid():
		_print_dates(String(doc.get("night", "")))
		if String(setting("follows")) == "document":
			var told: Dictionary = doc[setting("rows")] if doc.get(setting("rows")) is Dictionary else {}
			_choose(told)
			_seed = _number(doc, told)
			_stand()
		return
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
		var name_of := format.asked("opening_title") as TitledOver
		if name_of != null:
			name_of.ink = _top.look["ink"]


## Its look ([method DressedTop.of]), {} before it is first dressed.
func top_look() -> Dictionary:
	return _top.look


## What it hands its EnvironmentPart: the wide view and its lens as they are now, or the eye a recipe's whole top is seen by.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	if _is_laid():
		var home := LaidTop.home_of(_recipe)
		var eye: Vector3 = home["eye"]
		return {"camera": Transform3D(Basis.looking_at((home["aim"] as Vector3) - eye, Vector3.UP), eye),
			"fov": float(home["fov"])}
	var from: Transform3D = format.asked("top_seen", [], Transform3D()) if not _top.look.is_empty() else Transform3D()
	return _top.environment_inputs(from, format.world_camera.fov if format.world_camera != null else _top.vfov)


# --- laid from a recipe ----------------------------------------------------------------------------------------------------

## What it has printed, its dates counted from [param night] (`YYYY-MM-DD`; tonight for anything else).
func _print_dates(night: String) -> void:
	if night == _night:
		return
	_night = night
	var day := Macros.date_of(night)
	if day.is_empty():
		day = Macros.tonight()
	for k: String in _dated:
		(_printed[k] as Faces.Shown).fill(dates(_dated[k], day))


## What [param rows] (a face's `dated`: `{name: {days, as}}`) fill a face printed round [param day] with: the date so many `days`
## from it, written `as` a pattern ([method Macros.written]), or counted from the first of 1970 where it says none.
static func dates(rows: Dictionary, day: Dictionary) -> Dictionary:
	var out := {}
	for name: String in rows:
		var row: Dictionary = rows[name]
		var then := Macros.shifted(day, int(row.get("days", 0)))
		out[name] = Macros.written(then, String(row["as"])) if row.has("as") \
			else float(Macros.days_between({"year": 1970, "month": 1, "day": 1}, then))
	return out


## What the document gives beside the script ([ScriptPart]): what is chosen for the things, stood again where that changed while
## the same script plays ([param again]).
func given(told: Dictionary, again: bool) -> void:
	if _is_laid() and _choose(told) and again:
		_stand()


## What [param told] (a note's rows) chooses for its things and where a hand put them, taken: whether either changed.
func _choose(told: Dictionary) -> bool:
	var chosen := LaidTop.makes_of(_recipe, told)
	var placed := {}
	for k: String in ["places", "turns", "sizes"]:
		if told.get(k) is Dictionary:
			placed[k] = (told[k] as Dictionary).duplicate(true)
	if chosen == makes and placed == _placed:
		return false
	makes = chosen
	_placed = placed
	return true


## The script read ([method Format.part_took]): the labels it names and what it works.
func took(parsed: Dictionary, seed: int, _fresh: bool) -> void:
	if not _is_laid():
		return
	_wants = parsed["wants"]
	_labels = parsed["phones"]
	_seed = seed
	_stand()


## Laid again by number [param seed] while the note plays ([ScriptPart]).
func reseed(seed: int) -> void:
	_seed = seed
	if _is_laid():
		_stand()


## The top asked for as it is wanted now, where that is not how it was last asked for: on a worker while the show waits, or at
## once where pictures wait for what is built ([method SetPart.restand]).
func _stand() -> void:
	var key := "%s|%d|%s|%s" \
		% [",".join(_labels), _seed, ",".join(PackedStringArray(_wants.keys())), JSON.stringify([makes, _placed])]
	if key == _built_for:
		return
	_built_for = key
	var pictures := {}
	for k: String in _printed:
		pictures[k] = (_printed[k] as Faces.Shown).texture()
	for p in format.parts:
		if p.has_method("took_makes"):
			p.call("took_makes", makes)
	format.asked("generate", [{"labels": _labels, "seed": _seed, "tex": pictures, "wants": _wants.duplicate(),
		"makes": makes.duplicate(true), "placed": _placed}])


## The top its set part stood: the eye put where it looks at once, and what follows from where things stand planned again.
func stood(on: Dictionary) -> void:
	top = (on.get("generated", {}) as Dictionary).get("desk") as LaidTop
	if top == null or not _is_laid():
		return
	for p in format.parts:
		if p.has_method("snap"):
			p.call("snap")
	var spine := SpineState.of(format)
	if spine != null and spine.built_n > 0:
		format.part_by("spine").call(&"plan_after")


## The world posed whole, once every part has advanced.
func after_advance(_delta: float) -> void:
	if top != null and _is_laid():
		format.part_frame(format.now())
