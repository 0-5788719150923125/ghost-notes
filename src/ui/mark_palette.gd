extends VBoxContainer
class_name MarkPalette

## MarkPalette - the Insert list beside a text that takes marks: one button per mark a mode honors ([ScriptMarks]), grouped and
## colored as the highlighter colors them ([ScriptHighlighter]), each one click from being inserted at [member text_edit]'s caret
## (a selection becomes the mark's text), what each does shown below when it is pointed at, and under Voices a cue for each
## speaker the text already names ([method take_text]). Every editor of words beside marks has this one: the Episodes' and the
## Brief's ([ScriptWriter]) and an episode's script ([MadeText]).

var text_edit: TextEdit
var mode := "generative"
var _help: Label
var _speakers: HFlowContainer = null
var _speakers_head: Label = null
var _speaker_names := PackedStringArray()


## The palette for [param mode]'s marks, inserting into [param edit]; [param speakers] the words over its speakers' cues.
static func made(edit: TextEdit, for_mode: String, speakers := "Speakers") -> MarkPalette:
	var p := MarkPalette.new()
	p.text_edit = edit
	p.mode = for_mode
	p._build(speakers)
	return p


func _build(speakers: String) -> void:
	custom_minimum_size = Vector2(270, 0)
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
	var keys := ScriptMarks.for_mode(mode)
	for g: Variant in ScriptMarks.GROUPS:
		var color: Color = ScriptMarks.GROUPS[g]["color"]
		var mine: Array = []
		for k in keys:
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
	_help.custom_minimum_size = Vector2(0, 110)
	_help.add_theme_font_size_override("font_size", 12)
	_help.text = "Point at a mark to see what it does."
	_help.modulate = Color(1, 1, 1, 0.8)
	add_child(HSeparator.new())
	add_child(_help)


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
	b.tooltip_text = "%s\n\n%s" % [ScriptMarks.example(key), ScriptMarks.blurb(key, mode)]
	b.pressed.connect(func() -> void:
		ScriptMarks.insert(text_edit, key)
		text_edit.grab_focus())
	b.mouse_entered.connect(_explain.bind(key))
	b.focus_entered.connect(_explain.bind(key))
	return b


func _explain(key: String) -> void:
	_help.text = "%s\n%s\n\n%s" % [String((ScriptMarks.REGISTRY[key] as Dictionary)["label"]), ScriptMarks.example(key),
		ScriptMarks.blurb(key, mode)]


func _gap(px: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px)
	return c
