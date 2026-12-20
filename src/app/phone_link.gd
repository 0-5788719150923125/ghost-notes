extends PanelContainer
class_name PhoneLink

## PhoneLink - where a phone is joined to a desktop's notes ([LinkedNotes]): the repository the desktop backs up to, the token
## GitHub makes for it alone, and once joined how it stands. A sheet over the list ([PhoneShell]); back closes it.
##
## The token is typed once and never shown again. Test: tests/note/linked_notes_check.gd.

const HOW := ("Your desktop keeps its history in a private repository on GitHub. Give the same one here, and this phone shows those "
	+ "notes beside its own: both are kept, and what you write on either reaches the other.")
const TOKEN := ("GitHub makes the token: choose Only select repositories, that one repository, and under Permissions, Contents: "
	+ "Read and write. Copy it and paste it here.")

signal closed
## Joined, or looked again: what is listed may have changed.
signal joined

var s := 1.0
var repo: LineEdit
var token: LineEdit
var join: Button
var said: Label

var _form: VBoxContainer
var _stands: VBoxContainer
var _busy := false


func _init(scale := 1.0) -> void:
	s = scale
	visible = false
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col := Controls.column(roundi(14 * s))
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	var back := Controls.button("‹ Notes", "", func() -> void: closed.emit())
	back.flat = true
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.add_theme_font_size_override("font_size", roundi(14 * s))
	col.add_child(back)
	col.add_child(_words("Your desktop's notes", 20))

	_form = Controls.column(roundi(12 * s))
	col.add_child(_form)
	_form.add_child(_words(HOW, 13, 0.7))
	repo = _field("you/your-repository", LineEdit.KEYBOARD_TYPE_URL)
	_form.add_child(repo)
	_form.add_child(_words(TOKEN, 13, 0.7))
	_form.add_child(_act("Make a token on GitHub…", func() -> void: OS.shell_open(GitHub.NEW_TOKEN)))
	token = _field("Token", LineEdit.KEYBOARD_TYPE_PASSWORD)
	token.secret = true
	token.text_submitted.connect(func(_t: String) -> void: _join())
	_form.add_child(token)
	join = _act("Join", _join)
	_form.add_child(join)

	_stands = Controls.column(roundi(12 * s))
	col.add_child(_stands)
	_stands.add_child(_act("Look again now", func() -> void: joined.emit()))
	_stands.add_child(_act("Leave it", func() -> void:
		LinkedNotes.unlink()
		refresh()))

	said = _words("", 13)
	col.add_child(said)


func open() -> void:
	visible = true
	repo.text = LinkedNotes.linked()
	refresh()


## What stands now, said.
func refresh(why := "") -> void:
	if not visible:
		return
	var to := LinkedNotes.linked()
	_form.visible = to.is_empty()
	_stands.visible = not to.is_empty()
	join.disabled = _busy
	join.text = "Asking GitHub…" if _busy else "Join"
	said.modulate = Color(1.0, 0.75, 0.5) if not why.is_empty() or not LinkedNotes.fault.is_empty() else Color(1, 1, 1, 0.8)
	said.text = why if not why.is_empty() else "" if to.is_empty() else "%s\n%s" % [to, stands()]


## How it stands with the desktop, in a line.
static func stands() -> String:
	if not LinkedNotes.fault.is_empty():
		return "Not in step: " + LinkedNotes.fault
	if LinkedNotes.left > 0:
		return "%d still to fetch." % LinkedNotes.left
	if LinkedNotes.busy:
		return "Looking…"
	return "In step, last looked %s." % NoteTile.when(int(LinkedNotes.seen_at)) if LinkedNotes.seen_at > 0.0 else ""


func _join() -> void:
	if _busy:
		return
	_busy = true
	refresh()
	var why: String = await LinkedNotes.link(repo.text, token.text)
	_busy = false
	if why.is_empty():
		token.text = ""
		joined.emit()
	refresh(why)


func _words(text: String, px: int, light := 1.0) -> Label:
	var l := Controls.words(text, roundi(px * s))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.modulate = Color(1, 1, 1, light)
	return l


func _field(hint: String, kind: LineEdit.VirtualKeyboardType) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.virtual_keyboard_type = kind
	e.custom_minimum_size = Vector2(0, roundf(42 * s))
	e.add_theme_font_size_override("font_size", roundi(15 * s))
	return e


func _act(text: String, act: Callable) -> Button:
	var b := Controls.button(text, "", act)
	b.custom_minimum_size = Vector2(0, roundf(42 * s))
	b.add_theme_font_size_override("font_size", roundi(15 * s))
	return b
