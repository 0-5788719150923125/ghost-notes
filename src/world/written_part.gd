extends FormatPart
class_name WrittenPart

## WrittenPart - a script written by hand as it is read ([WrittenScript]), laid out on the page a pen writes: its lines, drawings,
## strikes and points made the page's actions ([PageState]), and what else its marks ask for handed to the parts that do it - the
## stills and the rests to whoever frames the page ([member PageState.stills_from], [member PageState.rests]), the points at the
## lens and the inks to the pen's gestures ([PenGesturesPart]), the passages read over a picture to the pictures over the frame
## ([PicturesPart]), each where the format has one. What the page lies on is another's ([TopPart], asked `dress_top`), and so are
## the pen's plan ([PenPart], its pace `ahead`) and the camera.
##
## Draws from the reading's document: `source`, and the block its setting `rows` names: the hand's `seed` and which `hand`, each
## sketch's SVG (`svgs`, by [method WrittenScript.sketches]' keys), TeX's layout of them (`ink`) and each picture's file
## (`pictures`). With none of them made yet it plays all the same: a sketch not drawn is not drawn.
##
## The pen writes a word or two ahead ([method PenPart.ahead_times]), and the voice waits where it cannot be (the rests in the
## script's own text, [method WrittenScript.speakable], sized by the same `how`: [method how_of]). A picture a hesitation stands
## before comes up as the pen is taken up again, [constant PenPlan.RESUME_LEAD] before the voice goes on. The subtitles caption
## only what cannot be read on the page ([method shown_words]).
##
## Test: tests/world/written_part_unit.gd, tests/legacy/bespoke/letter_check.gd.

const FIELDS := {
	"rows": {"label": "Rows", "type": "key", "default": "format",
		"blurb": "The document's block its seed, hand, drawings and pictures are in."},
	"sketcher": {"label": "Its drawer's rules", "type": "text", "default": "",
		"blurb": "The rules (rules/) an agent drawing its sketches is told ([SketchStep]); none: its sketches are never drawn."},
	"how": {"label": "How it is written", "type": "map", "fields": WrittenScript.SCHEMA["fields"], "default": {},
		"blurb": "The sheet, how it fills, and how long the writer stops for each mark ([WrittenScript])."},
}

## The parts beside it, found by their keys, never their classes: the page it lays out, the pen's gestures and the pictures over
## the frame (null where the format has none).
var _pg: FormatPart
var _gestures: FormatPart
var _pictures: FormatPart
var _page: PageState
var _spine: SpineState
var _rows := "format"
var _how := WrittenScript.How.new()

var _spans: Array = []         # its thoughts, stills, points at the lens and pictures ([method WrittenScript.parse])
var _shown := {}               # a spoken word a line writes -> true ([method shown_words])
var _pauses := {}              # a spoken word a hesitation follows -> true
var _laid := ""                # the document last laid out ("" for none yet)
## The hand's seed: how each word wavers and so where every line breaks, and the rests the voice takes with them. What the page
## lies on is drawn from its own number, so another desk changes nothing the voice says.
var _hand := 1


## How format [param key]'s definition has it written, for whoever sizes the voice's text.
static func how_of(key: String) -> WrittenScript.How:
	return WrittenScript.How.new(Format.part_settings(key, "written").get("how", {}) as Dictionary)


func took_parts() -> void:
	_pg = format.part_by("page")
	_gestures = format.part_by("pen_gestures")
	_pictures = format.part_by("pictures")
	_page = PageState.of(format)
	_spine = SpineState.of(format)
	_take_settings()


func settings_changed() -> void:
	_take_settings()


func _take_settings() -> void:
	_rows = String(setting("rows"))
	_how = WrittenScript.How.new(setting("how") as Dictionary)


## The pictures' plate stood over the world.
func mount(_st: SubViewport) -> void:
	if _pictures != null:
		_pictures.call(&"stand_plate", format)


# --- the document ------------------------------------------------------------------------------

## A reading bound again is laid out again.
func bind_captions(_subs: Variant) -> bool:
	_laid = ""
	return false


func release() -> void:
	_laid = ""


func took_document(doc: Dictionary, _changed: PackedStringArray) -> void:
	_lay(doc)


func before_advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if _laid.is_empty() and not format.document.is_empty():
		_lay(format.document)


## Document [param d] laid out, where it is not the one laid: what the page lies on and its light are the top's to dress again,
## and nothing written or said depends on them.
func _lay(d: Dictionary) -> void:
	var src := String(d.get("source", ""))
	var rows: Dictionary = d.get(_rows, {}) if d.get(_rows) is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	# hashed as they are, never printed first: every sketch's SVG made into one string, every time
	var key := "%d|%d|%s|%d|%d|%s" % [src.hash(), int(rows.get("seed", 0)), String(rows.get("hand", "")),
		hash(rows.get("svgs", {})), hash(rows.get("pictures", {})), " ".join(start)]
	if key == _laid:
		return
	_laid = key
	lay_out(src, rows, start, int(d.get("start_index", -1)))


## Script [param source] laid out from its block [param rows]; for a reading started mid-way its first words [param start]
## (normalized), [param near] the index they are about. Public for a test, which hands it one by hand.
func lay_out(source: String, rows: Dictionary, start := PackedStringArray(), near := -1) -> void:
	_hand = int(rows.get("seed", _hand))
	var ink: Dictionary = rows.get("ink", {}) if rows.get("ink") is Dictionary else {}
	var fonts: Dictionary = ink.get("fonts", {}) if ink.get("fonts") is Dictionary else {}
	_page.records = WorkInk.records_of(ink)
	_page.strokes = {}
	var lengths := {}
	for id: String in _page.records:
		var sched := Ink.schedule(Ink.strokes_of(_page.records[id], _hand, fonts)["strokes"], _hand)
		_page.strokes[id] = sched
		lengths[id] = float(sched["length"])
	var svgs: Dictionary = rows.get("svgs", {}) if rows.get("svgs") is Dictionary else {}
	var parsed := WrittenScript.parse(source, _hand, svgs, lengths, _page.records, Handwriting.of(String(rows.get("hand", ""))),
		_how)
	_page.actions = parsed["actions"]
	_page.first_pen = int(parsed["first_pen"])
	for a: Dictionary in _page.actions:
		if String(a["kind"]) == "pad-text":
			_page.strokes[String(a["id"])] = a["strokes"]
	var images := _take_spans(parsed["spans"])
	if _gestures != null:
		# (its pens are laid as what the page lies on is dressed, so before it)
		_gestures.call(&"take", _spans.filter(func(sp: Dictionary) -> bool: return String(sp["kind"]) == "camera"), parsed["pens"])
	format.asked("dress_top", [{_rows: rows.merged({"seed": _hand})}])
	if _pictures != null:
		_pictures.call(&"take", images, _hand)
	for p: String in parsed["ignored"]:
		push_warning("ghost: %s is in a paragraph the pen writes or draws through, and is not made" % p)
	var spoken: PackedStringArray = parsed["spoken"]
	_spine.spoken_n = spoken.size()
	_pauses = {}
	for k: int in parsed["pauses"]:
		_pauses[k] = true
	_page.rests = SteadyVoice.rests(parsed)
	_shown = {}
	for act: Dictionary in _page.actions:
		if String(act["kind"]) == "pad-text":
			for k in range(int(act["after"]), mini(int(act["after"]) + int(act["span"]), spoken.size())):
				_shown[k] = true
	if _pictures != null:
		_pictures.call(&"load_pictures",
			_picture_files(images, rows.get("pictures", {}) if rows.get("pictures") is Dictionary else {}))
	_pg.call(&"read_out", spoken, start, near, func() -> PackedFloat32Array: return SteadyVoice.starts(parsed))


## The script's [param spans] kept, the stills handed to the page: the pictures among them, one after a hesitation to come up as
## the pen is taken up again - from its first word back, never from the word before.
func _take_spans(spans: Array) -> Array:
	_spans = spans
	_page.stills_from = PackedInt32Array()
	_page.stills_to = PackedInt32Array()
	var images: Array = []
	for sp: Dictionary in spans:
		match String(sp["kind"]):
			"still":
				_page.stills_from.append(int(sp["from"]))
				_page.stills_to.append(int(sp["to"]))
			"image":
				if bool(sp.get("after_hesitation", false)):
					sp["fwd"] = INF
					sp["back"] = PenPlan.RESUME_LEAD
				images.append(sp)
	return images


## Every picture shown ([param images], its passages), by its key: [param paths] (key -> file) first, the painter's
## library for one not handed, none for one not painted.
static func _picture_files(images: Array, paths: Dictionary) -> Dictionary:
	var out := {}
	for s: Dictionary in images:
		var key := String(s["key"])
		var path := String(paths.get(key, ""))
		if path.is_empty() or not FileAccess.file_exists(path):
			path = Illustrations.path_for(key)
		if not path.is_empty() and FileAccess.file_exists(path):
			out[key] = ProjectSettings.globalize_path(path)
	return out


## What the pen asks of the script ([PenPart]): whether a still begins between spoken words [param from] and [param to] (the
## pen out of the way for it), whether word [param k] is read under a picture (nobody reads along), and whether a hesitation
## follows it (the writer stops there too).
func still_between(from: int, to: int) -> bool:
	for at in _page.stills_from:
		if at >= from and at <= to:
			return true
	return false


func pictured_at(k: int) -> bool:
	return FramePictures.over(k, _spans)


func hesitates_after(k: int) -> bool:
	return _pauses.has(k)


# --- the clock ----------------------------------------------------------------------------------

## The pictures up now, over the page.
func after_advance(_delta: float) -> void:
	if _pictures != null:
		_pictures.call(&"show", _page.now)


## What this format shows as pictures ([method Format.pictures_of], the note's Pictures card): every picture a passage is
## read over, each over the whole screen - never a sketch, which the pen draws ([Sketches]).
static func pictures_in(body: String) -> Array:
	return Manuscript.images(WrittenScript.pictures_only(body))


## The words read on the page, which the subtitles leave uncaptioned ([method SpinePart.captioned]): every word a line writes. A
## thought, a word the voice says that no line has is captioned, and so is everything while a picture covers the screen.
func shown_words() -> Dictionary:
	return _shown
