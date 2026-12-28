extends ConfirmationDialog
class_name CodeDialog

## CodeDialog - "New note from a code": where a world's code ([SeededWorld]) is pasted on the notes list, and its note made
## ([WorldNote]); left empty, a world nobody has seen is drawn. A code on the clipboard is there already. While the world is drawn
## it says so and how long it has been, and Cancel stops it; what is wrong with a code, or with what it drew, is said in place,
## the code there to mend.

const WIDE := 560

## Called with the path of the note made.
var then: Callable
var field: LineEdit

var _note: WorldNote
var _line: Label
var _since := 0


## Asked over [param host]; [param on_made] gets the note's path.
static func ask(host: Node, on_made: Callable) -> CodeDialog:
	var d := CodeDialog.new()
	d.then = on_made
	host.add_child(d)
	d.popup_centered(Vector2i(WIDE, 0))
	d.field.grab_focus()
	d.field.select_all()
	return d


func _init() -> void:
	title = "New note from a code"
	ok_button_text = "Make the note"
	dialog_hide_on_ok = false
	var box := Controls.column(8)
	add_child(box)
	field = LineEdit.new()
	field.placeholder_text = "Paste a code, or leave empty for a new world"
	field.tooltip_text = "A world's code, twelve letters and digits, as a release or a world's episode says it."
	field.max_length = 200
	box.add_child(field)
	_line = Controls.words("", 13)
	_line.visible = false
	_line.custom_minimum_size.x = WIDE - 40
	box.add_child(_line)
	register_text_enter(field)
	_note = WorldNote.new()
	add_child(_note)


func _ready() -> void:
	var held := SeededWorld.read_code(DisplayServer.clipboard_get()) \
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) \
		else {}
	if not held.is_empty():
		field.text = SeededWorld.code(held["kind"], held["seed"])
	confirmed.connect(make)
	canceled.connect(queue_free)
	_note.failed.connect(func(why: String) -> void:
		_drawing(false)
		_say(why))
	_note.made.connect(func(path: String) -> void:
		hide()
		if then.is_valid():
			then.call(path)
		queue_free())
	set_process(false)


## The world of the code in the field, on its way.
func make() -> void:
	if _note.drawing():
		return
	if field.text.strip_edges().is_empty():
		var seed := SeededWorld.seed_of("")
		field.text = SeededWorld.code(SeededWorld.kind_of(seed), seed)
	var why := _note.draw(field.text)
	if not why.is_empty():
		_say(why)
		return
	_since = Time.get_ticks_msec()
	_drawing(true)


func _drawing(on: bool) -> void:
	field.editable = not on
	get_ok_button().disabled = on
	set_process(on)


func _process(_delta: float) -> void:
	_say("Drawing %s and standing everything in it: %d s so far. Most take half a minute." % [_note.code,
		(Time.get_ticks_msec() - _since) / 1000])


func _say(what: String) -> void:
	if _line.text == what:
		return
	var lines := _line.get_line_count() if _line.visible else 0
	_line.text = what
	_line.visible = not what.is_empty()
	# (a window grows with what it holds, and lets go of none of it by itself)
	if _line.get_line_count() != lines:
		size = Vector2i(WIDE, 0)
