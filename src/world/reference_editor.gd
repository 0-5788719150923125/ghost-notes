extends HBoxContainer
class_name ReferenceEditor

## ReferenceEditor - one reference's words, written in the window its picture is shown whole in ([ReferenceCard], [PictureWindow],
## between the picture and its buttons, in a column centered in the window): a button for each of its pictures (a character's
## turnaround, faces and mouths) that shows that one, its name, the shorter names it is called by (a kind others name, [method
## References.called_of]), its words, and whatever its card adds under them (what a character carries, a beat's place). Each
## change is handed on as it is made ([signal edited]); the window keeps it as its pictures and versions are stepped through
## ([method PictureWindow.keep]), so nothing being written is lost.

## A field of the entry written: `title`, `called` or `text`, and what it says now.
signal edited(field: String, value: String)
## The picture of view [param view] asked to be shown.
signal view_picked(view: String)

## How tall its words are written in (px).
const WORDS_TALL := 150
## How much of the window's width its column takes, centered.
const WIDE := 0.66

var _col: VBoxContainer
var _views := {}   # view -> its button


## The editor of entry [param e], whose pictures are [param pics] (`{view, label}` each, [method References.pictures_of]), with
## [param extras] under its words.
func _init(e: Dictionary, pics: Array, extras: Array = []) -> void:
	add_theme_constant_override("separation", 0)
	_col = Controls.column(6)
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_col.size_flags_stretch_ratio = WIDE
	for i in 2:
		var side := Control.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.size_flags_stretch_ratio = (1.0 - WIDE) / 2.0
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(side)
		if i == 0:
			add_child(_col)
	var kind: Dictionary = References.KINDS.get(String(e.get("kind", "")), {})
	if pics.size() > 1:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var group := ButtonGroup.new()
		for p: Variant in pics:
			var view := String((p as Dictionary)["view"])
			var b := Button.new()
			b.toggle_mode = true
			b.button_group = group
			b.text = String((p as Dictionary)["label"])
			b.tooltip_text = "Show its %s." % b.text.to_lower()
			b.pressed.connect(func() -> void: view_picked.emit(view))
			_views[view] = b
			row.add_child(b)
		_col.add_child(row)
	_col.add_child(_heading("Name"))
	var name := LineEdit.new()
	name.text = String(e.get("title", ""))
	name.placeholder_text = "Its name"
	name.tooltip_text = "What it is called. A beat's panel draws whoever and wherever its words name as their sheets do."
	name.text_changed.connect(func(t: String) -> void: edited.emit("title", t))
	_col.add_child(name)
	if bool(kind.get("names", false)):
		_col.add_child(_heading("Also called"))
		var called := LineEdit.new()
		called.text = ", ".join(References.called_of(e))
		called.placeholder_text = "Shorter names, commas between"
		called.tooltip_text = ("The shorter names the others' words call it by - a first name, \"the shed\". Wherever another "
			+ "entry's words say one, its pictures are painted from this one's.")
		called.text_changed.connect(func(t: String) -> void: edited.emit("called", t))
		_col.add_child(called)
	_col.add_child(_heading("Words"))
	var words := TextEdit.new()
	words.text = String(e.get("text", ""))
	words.placeholder_text = String(kind.get("blurb", "Say what it is."))
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	words.custom_minimum_size.y = WORDS_TALL
	words.tooltip_text = "What it is: every picture of it is painted from these words, and every agent after is told them."
	words.text_changed.connect(func() -> void: edited.emit("text", words.text))
	_col.add_child(words)
	for c: Variant in extras:
		_col.add_child(c as Control)


## Its button for view [param view] shown pressed, the rest not.
func shown(view: String) -> void:
	for v: Variant in _views:
		(_views[v] as Button).set_pressed_no_signal(String(v) == view)


static func _heading(text: String) -> Label:
	var l := Controls.label(text, 12)
	l.modulate = Color(1, 1, 1, 0.7)
	return l
