extends Window
class_name PictureWindow

## PictureWindow - one picture at full size, in a window of its own: the picture, the words it was made from under it, and at its
## foot two centered rows - its buttons (what its owner adds: delete the one shown, Regenerate, Import..., then Show in folder,
## which opens the file manager at the picture's file on a desktop), and under them, last, its versions stepped through, as in
## every window that refines. A click on a picture opens it on the Pictures card ([IllustrationPanel]), on an episode's made
## pictures ([MadePictures]) and on the Upload card's thumbnail ([YouTubeCard]). Escape or the window's close hides it.
##
## What its owner keeps in it ([method keep]), between the picture and the line over its buttons, stays as it is filled again: a
## reference's words being written are not lost as its pictures and versions are stepped through; buttons kept with it lead its
## row of buttons.
##
## A Refine docks into it ([RefineDock]) and is not its own: filled again, it replaces only what it shows, clear of a refine
## standing open. What a painter refining the picture is doing is said under its words ([method say]), the refine open or not.
##
## What was sent to make it ([method sent]) is a toggle in its bar, What was sent: on, the words the painter was sent stand in
## place of its own (selectable, to be copied), who painted it above them, and a row of every picture attached in order under the
## picture, what each was for under it - a click shows one whole where the picture is, and Made shows the picture again.

## How tall a picture attached is shown in the row of what was sent (px).
const SENT_THUMB := 96

var _held: Control = null        # what it shows, replaced whole as it is filled
var _said: Label = null          # the line under the picture's words
var _status := ""
var _pic: TextureRect = null     # the picture shown, or an attachment in its place
var _desc: Label = null          # its words
var _bar: HBoxContainer = null   # its buttons, centered
var _steps: HBoxContainer = null # its versions stepped through, centered, under the buttons
var _col: VBoxContainer = null
var _path := ""                  # the picture's own file
var _sent_box: VBoxContainer = null  # what was sent, shown while its toggle is on
var _kept: Control = null        # its owner's controls over the buttons, kept as it is filled again
var _kept_buttons: Array = []    # its owner's buttons kept with them, first in the row of buttons
var _kept_focus: Control = null  # what had the focus in them as it was filled again, given it back


func _init() -> void:
	visible = false
	close_requested.connect(hide)
	window_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and (e as InputEventKey).pressed and (e as InputEventKey).keycode == KEY_ESCAPE:
			hide())


## What it holds: the picture at [param path], titled [param heading], [param words] under it; then its row of buttons - those
## kept ([method keep]), [param extras], buttons its owner made, and Show in folder last ([method show_in_folder]); and under it
## "version [param at] + 1 of [param count]" (or [param counted]'s word for what is stepped through) and [param note] after it,
## between a "‹ previous" and a "next ›" that call [param step] with -1 or 1 (the row left out where [param step] is not valid).
func fill(heading: String, path: String, words: String, at: int, count: int, note := "", step := Callable(),
		extras: Array = [], counted := "version") -> void:
	clear()
	title = heading
	var bg := PanelContainer.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_held = bg
	add_child(bg)
	RefineDock.keep_clear(self, bg)
	var col := Controls.column(8)
	bg.add_child(col)
	_col = col
	_path = path
	var pic := TextureRect.new()
	_pic = pic
	pic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var img := Image.load_from_file(path) if not path.is_empty() and FileAccess.file_exists(path) else null
	if img != null and not img.is_empty():
		pic.texture = ImageTexture.create_from_image(img)
	col.add_child(pic)
	var desc := Controls.words(words, 12)
	_desc = desc
	col.add_child(desc)
	# (always a line, so what is said coming and going never resizes the picture)
	_said = Label.new()
	_said.text = _status
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_said.add_theme_font_size_override("font_size", 12)
	_said.modulate = Color(1, 1, 1, 0.75)
	col.add_child(_said)
	var bar := _centered_row()
	_bar = bar
	col.add_child(bar)
	for b: Variant in _kept_buttons:
		if is_instance_valid(b):
			bar.add_child(b as Control)
	for b: Variant in extras:
		bar.add_child(b as Control)
	if Capabilities.desktop() and img != null and not img.is_empty():
		var shown := Controls.button("Show in folder",
			"Open your file manager at this picture's file:\n" + ProjectSettings.globalize_path(path), show_in_folder.bind(path))
		bar.add_child(shown)
	if step.is_valid():
		_steps = _centered_row()
		col.add_child(_steps)
		for dir: int in [-1, 1]:
			var b := Controls.button("‹ previous" if dir < 0 else "next ›", "", step.bind(dir))
			b.disabled = at + dir < 0 or at + dir >= count
			_steps.add_child(b)
			if dir < 0:
				_steps.add_child(Controls.label("%s %d of %d%s" % [counted, at + 1, count,
					("  " + note) if not note.is_empty() else ""]))
	_place_kept()


static func _centered_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	return row


## [param c], its owner's controls, between the picture and the line over its buttons from now on, kept as it is filled again;
## null for none; [param buttons] kept with them, first in its row of buttons. Those kept before are let go.
func keep(c: Control, buttons: Array = []) -> void:
	if c == _kept:
		_place_kept()
		return
	if _kept != null and is_instance_valid(_kept):
		if _kept.get_parent() != null:
			_kept.get_parent().remove_child(_kept)
		_kept.queue_free()
	_drop_kept_buttons()
	_kept = c
	_kept_buttons = buttons.duplicate()
	if _bar != null:
		for i in _kept_buttons.size():
			_bar.add_child(_kept_buttons[i] as Control)
			_bar.move_child(_kept_buttons[i] as Control, i)
	_place_kept()


## What its owner keeps in it shown, its kept buttons too, or hidden ([param on]).
func show_kept(on: bool) -> void:
	if kept() != null:
		_kept.visible = on
	for b: Variant in _kept_buttons:
		if is_instance_valid(b):
			(b as Control).visible = on


func _drop_kept_buttons() -> void:
	for b: Variant in _kept_buttons:
		if is_instance_valid(b):
			if (b as Node).get_parent() != null:
				(b as Node).get_parent().remove_child(b as Node)
			(b as Node).queue_free()
	_kept_buttons = []


## What its owner keeps in it, or null.
func kept() -> Control:
	return _kept if _kept != null and is_instance_valid(_kept) else null


func _place_kept() -> void:
	if kept() == null or _col == null or _kept.get_parent() == _col:
		return
	if _kept.get_parent() != null:
		_kept.get_parent().remove_child(_kept)
	_col.add_child(_kept)
	_col.move_child(_kept, _said.get_index())
	if _kept_focus != null and is_instance_valid(_kept_focus) and _kept_focus.is_inside_tree():
		_kept_focus.grab_focus()
	_kept_focus = null


func _notification(what: int) -> void:
	# (kept out of the tree between two fills: let go with it)
	if what == NOTIFICATION_PREDELETE:
		if kept() != null and _kept.get_parent() == null:
			_kept.free()
		for b: Variant in _kept_buttons:
			if is_instance_valid(b) and (b as Node).get_parent() == null:
				(b as Node).free()


## What was sent to make the picture shown: [param what] as [method Illustrations.sent_of] gives it (`{prompt, backend, model,
## effort, refs}`, each of `refs` `{path, as}`) - a What was sent toggle put in its bar, off. Nothing where [param what] is
## empty.
func sent(what: Dictionary) -> void:
	if _bar == null or what.is_empty():
		return
	var box := Controls.column(6)
	box.visible = false
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.size_flags_stretch_ratio = 0.7
	_sent_box = box
	var row := Controls.row(8)
	box.add_child(row)
	var shown: Array = [{"path": _path, "as": "made"}]
	shown.append_array(what.get("refs", []) as Array)
	for i in shown.size():
		var r: Dictionary = shown[i]
		var path := String(r.get("path", ""))
		var cell := Controls.column(2)
		var t := TextureRect.new()
		t.custom_minimum_size = Vector2(SENT_THUMB, SENT_THUMB)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
		if img != null and not img.is_empty():
			var k := float(SENT_THUMB) / float(maxi(img.get_width(), img.get_height()))
			img.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_BILINEAR)
			t.texture = ImageTexture.create_from_image(img)
		t.tooltip_text = ("Click to see what it made." if i == 0 else "Click to see it whole.\n" + path) if t.texture != null \
			else "Not on this computer any more:\n" + path
		t.gui_input.connect(func(ev: InputEvent) -> void:
			var b := ev as InputEventMouseButton
			if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
				_show_file(path))
		cell.add_child(t)
		var said := Controls.label("Made" if i == 0 else "%d · %s" % [i, String(r.get("as", ""))])
		said.add_theme_font_size_override("font_size", 11)
		said.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(said)
		row.add_child(cell)
	var who := String(what.get("backend", ""))
	for k: String in ["model", "effort"]:
		if not String(what.get(k, "")).is_empty():
			who += ", " + String(what[k])
	var by := Controls.label("Painted by %s, sent %d picture%s and these words:" % [who, shown.size() - 1,
		"" if shown.size() == 2 else "s"])
	by.add_theme_font_size_override("font_size", 12)
	box.add_child(by)
	var words := TextEdit.new()
	words.text = String(what.get("prompt", ""))
	words.editable = false
	words.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.custom_minimum_size = Vector2(0, 160)
	box.add_child(words)
	_col.add_child(box)
	_col.move_child(box, _desc.get_index() + 1)
	var toggle := Controls.button("What was sent", "The words and pictures its painter was sent to make it.", func() -> void:
		show_sent(not _sent_box.visible))
	toggle.toggle_mode = true
	toggle.name = "SentToggle"
	_bar.add_child(toggle)


## What was sent shown ([param on]), or the picture and its own words again.
func show_sent(on: bool) -> void:
	if _sent_box == null:
		return
	_sent_box.visible = on
	_desc.visible = not on
	var t := _bar.get_node_or_null("SentToggle") as Button
	if t != null:
		t.set_pressed_no_signal(on)
	if not on:
		_show_file(_path)


# The picture at [param path] shown where the picture is.
func _show_file(path: String) -> void:
	var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if _pic != null and img != null and not img.is_empty():
		_pic.texture = ImageTexture.create_from_image(img)


## The file manager opened at [param path], the file picked out where the file manager can do that.
static func show_in_folder(path: String) -> void:
	var full := ProjectSettings.globalize_path(path)
	if OS.shell_show_in_file_manager(full) != OK:
		push_warning("ghost: could not open a file manager at " + full)


## What is said of the picture under its words - what a painter refining it is doing, what came of it - kept as the window is
## filled again, until said again; "" says nothing.
func say(text: String) -> void:
	_status = text
	if _said != null and is_instance_valid(_said):
		_said.text = text


## Holds nothing of its own - at once, so what looks in it next finds only what is there. A refine docked into it stays.
func clear() -> void:
	if kept() != null and _kept.get_parent() != null:
		# (words being written in them keep their caret and the focus as the picture is shown again)
		var f := gui_get_focus_owner() if is_inside_tree() else null
		_kept_focus = f if f != null and _kept.is_ancestor_of(f) else null
		_kept.get_parent().remove_child(_kept)
	for b: Variant in _kept_buttons:
		if is_instance_valid(b) and (b as Node).get_parent() != null:
			(b as Node).get_parent().remove_child(b as Node)
	if _held != null and is_instance_valid(_held):
		remove_child(_held)
		_held.queue_free()
	_held = null
	_said = null
	_pic = null
	_desc = null
	_bar = null
	_steps = null
	_col = null
	_sent_box = null


## Opens it over [param host]'s view, most of its size.
func open_over(host: Control) -> void:
	var vp := host.get_viewport().get_visible_rect().size
	size = Vector2i(int(vp.x * 0.8), int(vp.y * 0.85))
	popup_centered()
