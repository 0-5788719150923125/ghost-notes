extends PanelContainer
class_name PhoneInside

## PhoneInside - what a desktop's note holds, on a phone: its own words, its episodes and the copies beside it ([method
## open_note]); and an episode's script read from top to bottom ([method open_script]), a tap on a passage opening it to be
## written in.
##
## A SCRIPT IS WRITTEN IN A PASSAGE AT A TIME ([method NoteMerge.passages]): the show's own marks stand between them, never shown
## where they could be broken. An episode with no script yet opens on its direction, and a planned one's direction is only read:
## the episode was made from it.
##
## Owned by [PhoneShell], which opens the editor on what [signal write] hands it. Test: tests/note/linked_notes_check.gd.

signal closed
## The note's own words are to be opened.
signal words(note: String)
## [param text], called [param named], is to be written in; [param keep] takes it back (`(text) -> String`, "" or why not).
signal write(named: String, text: String, keep: Callable)

const TAP_SLOP := 8.0

var s := 1.0
var note := ""
## The script read now, its place in the history; "" on the note itself.
var script_place := ""
## A card of [method _card] by what it opens: "words", a place, or "passage <i>".
var cards := {}

var _col: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _back: Button
var _color := Color.WHITE
var _episode := ""


func _init(scale := 1.0) -> void:
	s = scale
	visible = false
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var outer := Controls.column(roundi(10 * s))
	add_child(outer)
	_back = Controls.button("‹ Notes", "", back)
	_back.flat = true
	_back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_back.add_theme_font_size_override("font_size", roundi(14 * s))
	outer.add_child(_back)
	_title = Controls.words("", roundi(20 * s))
	outer.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_scroll)
	_col = Controls.column(roundi(10 * s))
	_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_col)


## Whether the note at [param path] holds more than its words here.
static func has_more(path: String) -> bool:
	return not LinkedNotes.episodes_of(path).is_empty() or not _copies_of(path).is_empty()


static func _copies_of(path: String) -> PackedStringArray:
	return NoteCopies.found(path) if not LinkedNotes.place_of(path).is_empty() else PackedStringArray()


## What it shows now: the episode read, or the note.
func title() -> String:
	return _title.text


## The cards it shows, and the rectangle they scroll in (global).
func shown() -> Array[Control]:
	var out: Array[Control] = []
	for c in _col.get_children():
		if c is PanelContainer and not c.is_queued_for_deletion():
			out.append(c)
	return out


func within() -> Rect2:
	return _scroll.get_global_rect()


## One step back: from a script to its note, from the note to the list.
func back() -> void:
	if script_place.is_empty():
		closed.emit()
	else:
		open_note(note)


func open_note(path: String) -> void:
	note = path
	script_place = ""
	_color = NoteTile.color_of(path, Components.attached_of(NoteStore.blocks_of(path)))
	_begin(NoteStore.title_of(path), "‹ Notes")
	var raw := FileAccess.get_file_as_string(path)
	_card("words", "Words", NoteStore.plain_of(String(FrontMatter.split(raw)["body"])), func() -> void: words.emit(note))
	var episodes := LinkedNotes.episodes_of(path)
	if not episodes.is_empty():
		_head("Episodes")
	for e in episodes:
		var script := String(e["script"])
		var direction := String(e["direction"])
		if not script.is_empty():
			_card(script, String(e["title"]), _read_words(LinkedNotes.text_at(script)),
				open_script.bind(script, String(e["title"])))
		elif bool(e["planned"]):
			_card(direction, String(e["title"]), LinkedNotes.text_at(direction), Callable())
		else:
			_card(direction, String(e["title"]), LinkedNotes.text_at(direction), func() -> void:
				write.emit("Direction", LinkedNotes.text_at(direction).strip_edges(), _keep_direction.bind(direction)))
	var copies := _copies_of(path)
	if not copies.is_empty():
		_head("Copies")
	for key in copies:
		var at := NoteCopies.folder_of(path).path_join(key)
		var text := FileAccess.get_file_as_string(at)
		_card(key, key.get_basename(), NoteStore.plain_of(text), func() -> void:
			write.emit(key.get_basename(), FileAccess.get_file_as_string(at), func(now: String) -> String:
				var why := NoteMerge.wrong_in(now)
				return why if not why.is_empty() else Files.write_text(at, now)))


static func _keep_direction(text: String, place: String) -> String:
	var why := Direction.problem(text)
	if text.strip_edges().is_empty():
		why = "an episode with no script is its direction: it needs some words"
	return why if not why.is_empty() else LinkedNotes.write(place, text.strip_edges() + "\n")


## The script kept under [param place], of the episode called [param named], read and tapped to be written in.
func open_script(place: String, named: String) -> void:
	script_place = place
	_episode = named
	_begin(named, "‹ " + NoteStore.title_of(note))
	var key := place.get_slice("/", 0)
	var parts := NoteMerge.passages(LinkedNotes.text_at(place), key)
	for i in parts.size():
		var said := String(parts[i]["words"]).strip_edges()
		if said.is_empty():
			continue
		_card("passage %d" % i, _chapter_in(said), _read_words(said), func() -> void:
			write.emit(named, said, _keep_passage.bind(place, key, i, String(parts[i]["mark"]))), 0)


static func _keep_passage(text: String, place: String, key: String, i: int, mark: String) -> String:
	var why := NoteMerge.wrong_in(text, key)
	if not why.is_empty():
		return why
	if text.strip_edges().is_empty():
		return "a passage needs some words"
	var now := LinkedNotes.text_at(place)
	var parts := NoteMerge.passages(now, key)
	if i >= parts.size() or String(parts[i]["mark"]) != mark:
		return "the desktop made this episode again meanwhile: copy these words, and open it anew"
	return LinkedNotes.write(place, NoteMerge.with_passage(now, key, i, text))


## Shown again as it is now, where it was scrolled to.
func refresh() -> void:
	if note.is_empty() or not FileAccess.file_exists(note):
		return
	var at := _scroll.scroll_vertical
	if script_place.is_empty():
		open_note(note)
	else:
		open_script(script_place, _episode)
	await get_tree().process_frame
	_scroll.scroll_vertical = at


func _begin(named: String, back_to: String) -> void:
	visible = true
	cards.clear()
	for c in _col.get_children():
		_col.remove_child(c)
		c.queue_free()
	_title.text = named
	_title.add_theme_color_override("font_color", _color.lightened(0.45))
	_back.text = back_to
	_scroll.scroll_vertical = 0


func _head(text: String) -> void:
	var l := Controls.label(text, roundi(13 * s))
	l.modulate = Color(1, 1, 1, 0.55)
	_col.add_child(l)


## A thing that can be tapped ([param act]; grayed where there is none), [param named] over [param text], [param lines] of it at
## most, 0 for all.
func _card(key: String, named: String, text: String, act: Callable, lines := 3) -> void:
	var box := PanelContainer.new()
	var on := act.is_valid()
	var flat := Controls.box(NoteTile.COL_BODY, roundi(6 * s), Color(_color if on else NoteTile.COL_DATE, 0.45), 1)
	flat.set_content_margin_all(roundf(12 * s))
	box.add_theme_stylebox_override("panel", flat)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var col := Controls.column(roundi(6 * s))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(col)
	if not named.is_empty():
		var l := Controls.words(named, roundi(16 * s))
		l.add_theme_color_override("font_color", _color.lightened(0.45) if on else NoteTile.COL_DATE)
		col.add_child(l)
	var said := Controls.words(text.strip_edges(), roundi(14 * s))
	said.add_theme_color_override("font_color", NoteTile.COL_WORDS if on else NoteTile.COL_DATE)
	said.add_theme_constant_override("line_spacing", roundi(3 * s))
	if lines > 0:
		said.max_lines_visible = lines
		said.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	col.add_child(said)
	_col.add_child(box)
	if on:
		cards[key] = act
		var down := [Vector2.INF]
		# (its presses go on to the list, which a finger dragged across it scrolls)
		box.gui_input.connect(func(e: InputEvent) -> void:
			var mb := e as InputEventMouseButton
			if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
				return
			if mb.pressed:
				down[0] = mb.global_position
			elif (down[0] as Vector2).distance_to(mb.global_position) <= TAP_SLOP * s:
				down[0] = Vector2.INF
				act.call())


static func _chapter_in(said: String) -> String:
	var m := RegEx.create_from_string("<!--\\s*chapter:\\s*([^\\n]*?)\\s*-->").search(said)
	return m.get_string(1) if m != null else ""


## A script's words as a reader sees them: who speaks before what they say, every other mark left out.
static func _read_words(script: String) -> String:
	var out := RegEx.create_from_string("<!--\\s*speaker:\\s*([^\\n]*?)\\s*-->").sub(script, "\n$1 -", true)
	out = NoteStore.plain_of(out)
	out = RegEx.create_from_string("\\[([^\\]\\n]*)\\]\\{[^}\\n]*\\}").sub(out, "$1", true)
	out = RegEx.create_from_string("[ \\t]+\\n").sub(out, "\n", true)
	out = RegEx.create_from_string("(?m)^(.+) -\\n+").sub(out, "$1 - ", true)
	return RegEx.create_from_string("\\n{3,}").sub(out, "\n\n", true).strip_edges()
