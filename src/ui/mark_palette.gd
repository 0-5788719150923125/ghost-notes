extends VBoxContainer
class_name MarkPalette

## MarkPalette - the Insert list beside a text that takes marks: one button per mark a mode honors ([ScriptMarks]), grouped and
## colored as the highlighter colors them ([ScriptHighlighter]), each one click from being inserted at [member text_edit]'s caret
## (a selection becomes the mark's text), what each does shown below when it is pointed at, and under Voices a cue for each
## speaker the text already names ([method take_text]). A mark the show writes itself (`stands`) is told of and not inserted.
##
## WHERE THEY ARE TOLD OF NEVER CHANGES SIZE as they are gone over: it is as tall as the longest of them needs at this width
## ([method _fit]), at most [constant HELP_MOST] of the whole, past which it scrolls. Every editor of words beside marks has this one: the Episodes' and the
## Brief's ([ScriptWriter]) and an episode's script ([MadeText]).

const HELP_MOST := 0.4
const HELP_SIZE := 12

var text_edit: TextEdit
var mode := "generative"
## The parts of the format the text is shown in, null where that is not known ([method ScriptMarks.for_mode]).
var parts: Variant = null
var _help: Label
var _help_box: ScrollContainer
var _keys := PackedStringArray()
var _speakers: HFlowContainer = null
var _speakers_head: Label = null
var _speaker_names := PackedStringArray()


## The palette for [param mode]'s marks, inserting into [param edit]; [param speakers] the words over its speakers' cues, [param
## of_parts] the parts of the format it is shown in.
static func made(edit: TextEdit, for_mode: String, speakers := "Speakers", of_parts: Variant = null) -> MarkPalette:
	var p := MarkPalette.new()
	p.text_edit = edit
	p.mode = for_mode
	p.parts = of_parts
	p._build(speakers)
	return p


func _build(speakers: String) -> void:
	custom_minimum_size = Vector2(300, 0)
	add_theme_constant_override("separation", 6)
	add_child(Controls.label("Insert", 16))
	var intro := Controls.words("Click to insert at the cursor. A selection becomes the mark's text.", 11)
	intro.modulate = Color(1, 1, 1, 0.6)
	add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	scroll.add_child(box)
	_keys = ScriptMarks.for_mode(mode, parts)
	for g: Variant in ScriptMarks.GROUPS:
		var color: Color = ScriptMarks.GROUPS[g]["color"]
		var mine: Array = []
		for k in _keys:
			if String(ScriptMarks.REGISTRY[k]["group"]) == g:
				mine.append(k)
		if mine.is_empty():
			continue
		var gl := Controls.label(String(ScriptMarks.GROUPS[g]["label"]), 12)
		gl.add_theme_color_override("font_color", color)
		if box.get_child_count() > 0:
			box.add_child(_gap(6))
		box.add_child(gl)
		for k: Variant in mine:
			box.add_child(_mark_button(String(k), color))
		if g == "voices":
			_speakers_head = Label.new()
			_speakers_head.text = speakers
			_speakers_head.add_theme_font_size_override("font_size", 11)
			_speakers_head.modulate = Color(1, 1, 1, 0.6)
			_speakers_head.visible = false
			box.add_child(_speakers_head)
			_speakers = HFlowContainer.new()
			box.add_child(_speakers)
	_help = Label.new()
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_help.add_theme_font_size_override("font_size", HELP_SIZE)
	_help.text = "Point at a mark to see what it does."
	_help.modulate = Color(1, 1, 1, 0.8)
	add_child(HSeparator.new())
	_help_box = ScrollContainer.new()
	_help_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_help_box.add_child(_help)
	add_child(_help_box)
	resized.connect(_fit)
	_fit()


# The room what they do is said in: as much as the longest needs, and the same for all of them.
func _fit() -> void:
	var wide := maxf(size.x, custom_minimum_size.x)
	var font := _help.get_theme_font("font")
	var line := font.get_height(HELP_SIZE)
	var apart := float(_help.get_theme_constant("line_spacing"))
	var tall := 0.0
	for k in _keys:
		var high := font.get_multiline_string_size(_told(k), HORIZONTAL_ALIGNMENT_LEFT, wide, HELP_SIZE).y
		tall = maxf(tall, high + roundf(high / line) * apart)
	if size.y > 0.0:
		tall = minf(tall, size.y * HELP_MOST)
	if absf(_help_box.custom_minimum_size.y - ceilf(tall)) > 0.5:
		_help_box.custom_minimum_size.y = ceilf(tall)


## The speakers [param text] names, each a cue under Voices (the narrator left out where it is implied, never cued): built again
## only where they changed.
func take_text(text: String) -> void:
	var names := Manuscript.speakers(text)
	if names == _speaker_names or _speakers == null:
		return
	_speaker_names = names
	for c in _speakers.get_children():
		c.queue_free()
	var cued := names.duplicate()
	if cued.size() > 0 and cued[0] == Manuscript.NARRATOR and not ("speaker: " + Manuscript.NARRATOR) in text:
		cued.remove_at(0)
	_speakers_head.visible = not cued.is_empty()
	for n in cued:
		var b := Button.new()
		b.text = n
		b.tooltip_text = "Insert a cue handing the text after it to %s." % n
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			ScriptMarks.insert(text_edit, "speaker", n)
			text_edit.grab_focus())
		_speakers.add_child(b)


func _mark_button(key: String, color: Color) -> Button:
	var e: Dictionary = ScriptMarks.REGISTRY[key]
	var b := Button.new()
	b.text = String(e["label"])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.flat = true
	b.add_theme_color_override("font_color", color)
	if bool(e.get("stands", false)):
		b.modulate = Color(1, 1, 1, 0.6)
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		b.pressed.connect(func() -> void:
			ScriptMarks.insert(text_edit, key)
			text_edit.grab_focus())
	b.mouse_entered.connect(_explain.bind(key))
	b.focus_entered.connect(_explain.bind(key))
	return b


func _explain(key: String) -> void:
	_help.text = _told(key)
	_help_box.scroll_vertical = 0


func _told(key: String) -> String:
	return "%s\n%s\n\n%s" % [String((ScriptMarks.REGISTRY[key] as Dictionary)["label"]), ScriptMarks.example(key),
		ScriptMarks.blurb(key, mode)]


func _gap(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px)
	return c
