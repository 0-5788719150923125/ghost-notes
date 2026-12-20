extends VBoxContainer
class_name MadePictures

## MadePictures - what a show's agents painted for its episode, seen: each picture the episode's maker
## says its agents made ([method EpisodeFeed.made_pictures]) as an entry ([EntryCard]), its thumbnail and its
## row's name, one click from full size ([PictureWindow]), stepped through in the order they were made. Its ×
## stands grayed: a step is kept, never deleted, and making one again is its row's, on the Pipeline card
## (docs.py "one pipeline"), or where its record's `again` says. It sits on the Pictures card ([PicturesCard]) and names no
## maker. Its thumbnails are made on a worker ([StickerThumbs]) and set as each is read.

## A thumbnail's longest side (pixels).
const THUMB := 96
## How many lines of what a picture is of are shown under its name (its whole words on hover).
const ABOUT_LINES := 3

var _feed_of := Callable()       # () -> EpisodeFeed or null
var _shown: Array = []           # the records shown, `{path, label, row, group}`, and where one says so `about` and `again`
var _stamp := ""                 # what was shown, by path, change time and words: rebuilt only when that changes
var _flow: VBoxContainer
var _heading: Label
var _entries: EntryList
var _window: PictureWindow = null
var _small := StickerThumbs.new()  # each picture made small on a worker
var _unfilled: Array = []        # [button, path] still waiting for their small picture


func _init() -> void:
	add_theme_constant_override("separation", 6)
	_heading = Label.new()
	_heading.text = "Made for this episode"
	_heading.add_theme_font_size_override("font_size", 12)
	_heading.modulate = Color(1, 1, 1, 0.7)
	add_child(_heading)
	_flow = VBoxContainer.new()
	_flow.add_theme_constant_override("separation", 4)
	add_child(_flow)
	_entries = EntryList.new(_flow)
	visible = false


## Where its pictures come from: [param feed_of] () -> [EpisodeFeed] (or null, none).
func follow(feed_of: Callable) -> void:
	_feed_of = feed_of


## The pictures made now, read again: whether there are any. Rebuilt only when what is there changed.
func refresh() -> bool:
	var feed: Variant = _feed_of.call() if _feed_of.is_valid() else null
	var list: Array = (feed as EpisodeFeed).made_pictures() if feed is EpisodeFeed else []
	var parts := PackedStringArray()
	for r: Variant in list:
		var p := String((r as Dictionary)["path"])
		parts.append("%s@%d %s %s %s" % [p, FileAccess.get_modified_time(p), String((r as Dictionary)["label"]),
			String((r as Dictionary).get("about", "")), String((r as Dictionary).get("again", ""))])
	var stamp := "|".join(parts)
	if stamp != _stamp:
		_stamp = stamp
		_shown = list
		_build()
	visible = not _shown.is_empty()
	return visible


## What it shows: the records, in order.
func shown() -> Array:
	return _shown


func _build() -> void:
	var rows: Array[EntryList.Row] = []
	for r: Dictionary in _shown:
		var path := String(r["path"])
		rows.append(EntryList.Row.new(path, [r, FileAccess.get_modified_time(path)], _entry.bind(r)))
	_entries.show_rows(rows)
	_fill()


func _entry(r: Dictionary) -> EntryCard:
	var en := Entry.new(String(r["path"]), String(r["label"]), String(r.get("about", "")),
		"%s - click its picture to see it full size" % String(r["label"]))
	en.remove_off = String(r["again"]) if r.has("again") \
		else "Made by the episode's agents, and kept: a step is never deleted. To make it again, use its row on the Pipeline card."
	var b := TextureButton.new()
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(THUMB, THUMB)
	b.tooltip_text = "%s - click to see it full size" % String(r["label"])
	_unfilled.append([b, String(r["path"])])
	b.pressed.connect(func() -> void: _open(_shown.find(r)))
	en.picture = b
	var e := EntryCard.of(en)
	e.name_label.add_theme_font_size_override("font_size", 11)
	# (wrapped, never trimmed: a label that wraps and trims asks for no height at all)
	e.name_label.clip_text = false
	e.name_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	e.name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not en.line.is_empty():
		e.hold_lines(ABOUT_LINES)
	return e


func _process(_delta: float) -> void:
	_fill()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_small.release()


# Each thumbnail whose small picture is read set, the rest left for a later frame; nothing left, it stops looking.
func _fill() -> void:
	var left: Array = []
	for u: Array in _unfilled:
		var b: TextureButton = u[0]
		if not is_instance_valid(b):
			continue
		var img: Variant = _small.of(String(u[1]))
		if img is Image and not (img as Image).is_empty():
			b.texture_normal = ImageTexture.create_from_image(img)
		elif img == null and FileAccess.file_exists(String(u[1])):
			left.append(u)
	_unfilled = left
	set_process(not _unfilled.is_empty())


## Picture [param i] full size, its neighbours a step away.
func _open(i: int) -> void:
	if _shown.is_empty():
		return
	i = clampi(i, 0, _shown.size() - 1)
	if _window == null:
		_window = PictureWindow.new()
		add_child(_window)
	var r: Dictionary = _shown[i]
	var words := String(r["again"]) if r.has("again") else ("Painted by the episode's agents. To paint it again, use its row "
		+ "on the Pipeline card: %s." % String(r["label"]) if not String(r.get("row", "")).is_empty()
		else "Painted by the episode's agents.")
	_window.fill(String(r["label"]), String(r["path"]), words, i, _shown.size(), "", func(d: int) -> void: _open(i + d), [], "picture")
	if not _window.visible:
		_window.open_over(self)
