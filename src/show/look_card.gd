extends VBoxContainer
class_name LookCard

## LookCard - the Look: a post-process over the whole picture, one row per filter in [constant
## Filters.REGISTRY] (next/notes.md; one card per section, in every panel that has it).
##
## It is the Director's, like the format, so a look set here is the look of every session: a reading, a
## song in Auto mode and an export render (a second process against the same settings
## file).
##
## A dial per filter, not a picker: every filter is independently switchable and all are applied in one pass in the registry's
## order. A filter off is its dial unset, dimmed where it lands once moved (its registry `default`); ↺ turns it off.
##
## Its block in a document is `look:` (every filter named, off ones at 0), `subtitles:` (how the line
## reveals its words, [constant Subtitles.REVEALS]) and `tonemap:` with `tonemap_adjust:` (the tonemapper
## a 3D set is shown through and the adjustments made to each, [Tonemaps]; a block naming none is Filmic).
##
## The tonemapper is a picker and three dials: one at a time, each with its own preset; the dials are
## that tonemapper's own adjustments, so switching shows where it was left, and each dial's ↺ puts it back to its preset.

## The block this card keeps under a document's `ghost:` key.
const KEY := "look"

var _filter_summary: Label
## The rows, all drawn by one form: a dial per filter, the tonemapper and its adjustments, and the subtitles' reveal.
var _form: SchemaForm


## This card for a note's panel, from what the panel says of itself ([method NoteCards.make]):
## it asks nothing of it.
static func for_note(_ctx: Dictionary) -> LookCard:
	return LookCard.new()


func _init() -> void:
	add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	add_child(head)
	var title := Label.new()
	title.text = "Look"
	title.custom_minimum_size = Vector2(72, 0)
	title.add_theme_font_size_override("font_size", 12)
	head.add_child(title)
	_filter_summary = Label.new()
	_filter_summary.add_theme_font_size_override("font_size", 11)
	_filter_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_filter_summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_filter_summary.modulate = Color(1, 1, 1, 0.6)
	head.add_child(_filter_summary)
	_form = SchemaForm.bound(_rows(), _read, func(k: String, v: Variant) -> void:
		_write(k, v)
		refresh())
	add_child(_form)
	refresh()


## The form's rows: a dial per filter ([constant Filters.REGISTRY]), the tonemapper ([constant Tonemaps.REGISTRY]) and its
## adjustments ([constant Tonemaps.ADJUSTMENTS]), and how the subtitles reveal a line ([constant Subtitles.REVEALS]).
static func _rows() -> Dictionary:
	var rows := {}
	for k in Filters.REGISTRY:
		rows[k] = {"type": "fraction", "label": Registry.label(Filters.REGISTRY, k), "unset": 0.0,
			"default": float(Registry.field(Filters.REGISTRY, k, "default", 0.5)),
			"blurb": Registry.blurb(Filters.REGISTRY, k) + "\n\nHow much of it: the top of every range here is deliberately too "
				+ "much, so the interesting settings are in the middle. Dimmed, it is off; moved, it is on; ↺ turns it off."}
	rows["tonemap"] = {"type": "choice", "label": "Tonemapper", "default": Tonemaps.DEFAULT, "options": Tonemaps.REGISTRY.keys(),
		"labels": {}, "tips": {},
		"blurb": "How a 3D set's light is brought down to what a screen can show - the card table, the desk, the book, the tablet. Each has a preset of its own, and the dials below are kept for each apart."}
	for k in Tonemaps.REGISTRY:
		rows["tonemap"]["labels"][k] = Registry.label(Tonemaps.REGISTRY, k)
		rows["tonemap"]["tips"][k] = Registry.blurb(Tonemaps.REGISTRY, k)
	for n in Tonemaps.ADJUSTMENTS:
		rows[n] = (Tonemaps.ADJUSTMENTS[n] as Dictionary).merged({"type": "number"})
	rows["subtitles"] = {"type": "choice", "label": "Subtitles", "default": "karaoke", "options": Subtitles.REVEALS.keys(),
		"labels": {}, "tips": Subtitles.REVEALS, "blurb": "How the subtitles reveal each line."}
	for k in Subtitles.REVEALS:
		rows["subtitles"]["labels"][k] = String(k).capitalize()
	return rows


## A row's value, as the Director holds it.
func _read(k: String) -> Variant:
	if Filters.REGISTRY.has(k):
		return Director.filter_amount(k)
	if Tonemaps.ADJUSTMENTS.has(k):
		return Director.tonemap_adjustments()[k]
	return Director.tonemap if k == "tonemap" else Director.subtitle_reveal


## ...and set: the Director takes it and saves it.
func _write(k: String, v: Variant) -> void:
	if Filters.REGISTRY.has(k):
		Director.set_filter(k, float(v))
	elif Tonemaps.ADJUSTMENTS.has(k):
		Director.set_tonemap_adjust(k, float(v))
	elif k == "tonemap":
		Director.set_tonemap(String(v))
	else:
		Director.set_subtitle_reveal(String(v))


## The one-line summary beside the heading - what is actually on, in pipeline order.
func refresh() -> void:
	if _filter_summary == null or not is_instance_valid(_filter_summary):
		return
	var text := Filters.describe(Director.resolved_filters())
	# the tonemapper leads, once it is not the one every set was tuned in
	if Director.tonemap != Tonemaps.DEFAULT:
		text = Registry.label(Tonemaps.REGISTRY, Director.tonemap) + ("" if text == "none" else ", " + text)
	_filter_summary.text = text
	_filter_summary.tooltip_text = ("Applied to the WHOLE picture, in this order, after "
		+ "every scene has drawn - and to nothing above it, so the subtitles stay clean. "
		+ "It is a Director setting like Format, so it is also the look of a song in Auto "
		+ "mode and of an export render.\n\nOn now: " + text)


## The rows, back from the Director after a document set them.
func sync_rows() -> void:
	_form.refresh()
	refresh()


## The block for a document: every filter named, off ones at 0.
func capture() -> Dictionary:
	var looks := {}
	for k in Filters.REGISTRY:
		looks[k] = snappedf(Director.filter_amount(k), 0.01)
	var out := {"filters": looks, "subtitles": Director.subtitle_reveal, "tonemap": Director.tonemap}
	# only the tonemappers someone adjusted: one never touched is at its preset
	var adjust := {}
	for key in Director.tonemap_adjust:
		var a: Dictionary = Director.tonemap_adjust[key]
		var snapped := {}
		for n in a:
			snapped[n] = snappedf(float(a[n]), 0.01)
		adjust[key] = snapped
	if not adjust.is_empty():
		out["tonemap_adjust"] = adjust
	return out


## ...and back: every filter the block names set, every one it leaves out off.
func apply(block: Dictionary) -> void:
	if block.get("filters") is Dictionary:
		for k in Filters.REGISTRY:
			Director.set_filter(k, float((block["filters"] as Dictionary).get(k, 0.0)))
	if block.get("subtitles") is String:
		Director.set_subtitle_reveal(String(block["subtitles"]))
	if block.get("tonemap") is String or block.get("tonemap_adjust") is Dictionary:
		Director.set_tonemap_all(String(block.get("tonemap", Tonemaps.DEFAULT)), block.get("tonemap_adjust", {}))
	if block.get("filters") is Dictionary or block.get("subtitles") is String or block.has("tonemap") \
		or block.has("tonemap_adjust"):
		sync_rows()
